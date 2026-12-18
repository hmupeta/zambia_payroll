require "csv"

module Payroll
  class ReconcileBankStatement
    Result = Data.define(:matched, :unmatched, :errors)

    def self.call(batch:, io:)
      new(batch: batch, io: io).call
    end

    def initialize(batch:, io:)
      @batch = batch
      @io = io
    end

    def call
      content = @io.respond_to?(:read) ? @io.read : @io.to_s
      content = content.dup.force_encoding("UTF-8").sub(/\A\xEF\xBB\xBF/, "")

      csv = CSV.parse(content, headers: true, header_converters: ->(h) { h.to_s.strip.downcase.gsub(/\s+/, "_") })
      missing = %w[reference status] - csv.headers.compact
      raise ArgumentError, "Missing required columns: #{missing.join(', ')}" if missing.any?

      matched = 0
      unmatched = []
      errors = []

      csv.each_with_index do |row, idx|
        line_no = idx + 2
        ref = row["reference"].to_s.strip
        next if ref.blank?

        line = @batch.lines.find_by(reference: ref)
        if line.nil?
          unmatched << "Row #{line_no}: reference '#{ref}' not found in this batch."
          next
        end

        st = row["status"].to_s.strip.downcase
        txn = row["bank_txn_ref"].to_s.strip.presence

        if %w[paid success completed].include?(st)
          line.update!(status: "paid", bank_txn_ref: txn, paid_at: Time.current, failure_reason: nil)
          Payslip.where(id: line.payslip_id).update_all(status: "paid", updated_at: Time.current)
          matched += 1
        elsif %w[failed rejected returned error].include?(st)
          reason = row["failure_reason"].to_s.strip.presence || "Bank rejected payment"
          line.update!(status: "failed", bank_txn_ref: txn, failure_reason: reason)
          Payslip.where(id: line.payslip_id).update_all(status: "failed", updated_at: Time.current)
          matched += 1
        else
          errors << "Row #{line_no}: unknown status '#{st}'."
        end
      end

      recompute_batch_status!
      Result.new(matched: matched, unmatched: unmatched, errors: errors)
    end

    private

    def recompute_batch_status!
      lines = @batch.lines.reload
      total = lines.count
      paid  = lines.where(status: "paid").count
      failed = lines.where(status: "failed").count

      if paid == total && total > 0
        @batch.update!(status: "paid")
      elsif failed == total && total > 0
        @batch.update!(status: "failed")
      elsif paid + failed > 0
        @batch.update!(status: "partially_paid")
      end
    end
  end
end
