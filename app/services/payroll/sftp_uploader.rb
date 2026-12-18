require "net/sftp"
require "stringio"

module Payroll
  class SftpUploader
    Result = Data.define(:success, :remote_path, :error)

    def self.call(batch:, tenant:, csv_data:)
      new(batch: batch, tenant: tenant, csv_data: csv_data).call
    end

    def initialize(batch:, tenant:, csv_data:)
      @batch = batch
      @tenant = tenant
      @csv_data = csv_data
    end

    def call
      return Result.new(success: false, remote_path: nil, error: "SFTP not enabled for this tenant") unless @tenant.sftp_enabled?
      return Result.new(success: false, remote_path: nil, error: "Missing SFTP host/username/password") if missing_credentials?

      remote_path = build_remote_path
      remote_dir  = File.dirname(remote_path)

      Net::SFTP.start(
        @tenant.sftp_host,
        @tenant.sftp_username,
        port: @tenant.sftp_port || 22,
        password: @tenant.sftp_password
      ) do |sftp|
        sftp.mkdir!(remote_dir) rescue nil # ignore if directory already exists
        sftp.upload!(StringIO.new(@csv_data), remote_path)
      end

      Result.new(success: true, remote_path: remote_path, error: nil)
    rescue StandardError => e
      Result.new(success: false, remote_path: nil, error: "#{e.class}: #{e.message}")
    end

    private

    def missing_credentials?
      @tenant.sftp_host.blank? || @tenant.sftp_username.blank? || @tenant.sftp_password.blank?
    end

    def build_remote_path
      base = @tenant.sftp_remote_path.presence || "/incoming"
      base = "/#{base}" unless base.start_with?("/")
      "#{base}/#{@batch.filename}"
    end
  end
end
