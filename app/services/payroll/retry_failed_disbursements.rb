module Payroll
  class RetryFailedDisbursements
    def self.call(batch:, tenant:)
      new(batch: batch, tenant: tenant).call
    end

    def initialize(batch:, tenant:)
      @batch = batch
      @tenant = tenant
    end

    def call
      failed_lines = @batch.lines.where(status: %w[failed returned]).to_a
      raise ArgumentError, "No failed lines to retry." if failed_lines.empty?

      new_batch = nil
      ActiveRecord::Base.transaction do
        new_batch = DisbursementBatch.create!(
          payroll_run: @batch.payroll_run,
          bank_key: @batch.bank_key,
          filename: @batch.filename.sub(/\.csv\z/, "") + "_RETRY#{Time.current.strftime('%Y%m%d%H%M%S')}.csv",
          channel: @batch.channel,
          parent_batch_id: @batch.id,
          status: "generated",
          generated_at: Time.current,
          total_amount: failed_lines.sum { |l| l.amount.to_d },
          line_count: failed_lines.size
        )

        failed_lines.each do |line|
          next_attempt = line.attempt + 1
          new_ref = "PAY-#{line.payslip.payroll_run_id}-#{line.payslip_id}-R#{next_attempt}"
          DisbursementLine.create!(
            disbursement_batch: new_batch,
            payslip: line.payslip,
            beneficiary_name: line.beneficiary_name,
            account_number: line.account_number,
            bank_name: line.bank_name,
            amount: line.amount,
            reference: new_ref,
            status: "pending",
            payment_method: line.payment_method,
            wallet_number: line.wallet_number,
            attempt: next_attempt
          )
        end
      end

      new_batch
    end
  end
end
