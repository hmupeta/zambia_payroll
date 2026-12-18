module Payroll
  class DisbursementBatchSubmitter
    def self.call(batch:, tenant:)
      new(batch: batch, tenant: tenant).call
    end

    def initialize(batch:, tenant:)
      @batch = batch
      @tenant = tenant
    end

    def call
      raise ArgumentError, "Batch already paid." if @batch.status == "paid"
      raise ArgumentError, "Only generated/uploaded batches can be submitted." unless %w[generated uploaded].include?(@batch.status)

      gateway = Payroll::PayoutGateways.for(tenant: @tenant, batch: @batch)
      @batch.update!(channel: "mobile_money_api") if @batch.mobile_money?

      submitted = 0
      failed = 0

      @batch.lines.where(status: "pending").find_each do |line|
        begin
          res = gateway.submit_payout(line)
          if res[:status] == "failed"
            line.update!(status: "failed", failure_reason: res[:message])
            failed += 1
          else
            line.update!(status: "submitted", provider_txn_id: res[:provider_txn_id])
            submitted += 1
          end
        rescue StandardError => e
          line.update!(status: "failed", failure_reason: e.message)
          failed += 1
        end
      end

      @batch.update!(
        status: submitted > 0 ? "submitted" : "failed",
        submitted_at: Time.current
      )

      { submitted: submitted, failed: failed }
    end
  end
end
