require "digest"

module Payroll
  class DisbursementBatchBuilder
    MOBILE_KEYS = %w[mtn_momo airtel_money zamtel_money].freeze

    def self.call(payroll_run:, bank_key:, tenant:)
      new(payroll_run: payroll_run, bank_key: bank_key, tenant: tenant).call
    end

    def initialize(payroll_run:, bank_key:, tenant:)
      @run = payroll_run
      @bank_key = bank_key.to_s.downcase
      @tenant = tenant
    end

    def call
      raise ArgumentError, "Payroll run must be approved & locked before generating a disbursement batch." unless @run.approved_or_locked?

      existing = DisbursementBatch.find_by(payroll_run_id: @run.id, bank_key: @bank_key)
      return existing if existing.present? && !existing.can_regenerate?

      groups = Payroll::GroupPayslipsByBank.call(@run)
      payslips = groups[@bank_key] || groups[@bank_key.upcase]

      if payslips.blank?
        raise ArgumentError, "No employees found for bank '#{@bank_key}'. Available keys: #{groups.keys.inspect}"
      end

      filename = "#{@bank_key.upcase}_SALARY_#{@run.period_year}_#{@run.period_month.to_s.rjust(2, '0')}.csv"
      channel = MOBILE_KEYS.include?(@bank_key) ? "mobile_money_api" : "bank_file"

      batch = existing || DisbursementBatch.new(
        payroll_run: @run,
        bank_key: @bank_key,
        filename: filename
      )

      batch.assign_attributes(
        filename: filename,
        channel: channel,
        status: "generated",
        generated_at: Time.current,
        total_amount: payslips.sum { |ps| ps.net_pay.to_d },
        line_count: payslips.size
      )
      batch.save!

      batch.lines.destroy_all
      payslips.each do |ps|
        emp = ps.employee
        DisbursementLine.create!(
          disbursement_batch: batch,
          payslip: ps,
          beneficiary_name: ps.employee_name,
          account_number: emp.bank_account_number,
          bank_name: emp.bank_name,
          wallet_number: emp.mobile_money_number,
          payment_method: emp.payment_method,
          amount: ps.net_pay,
          reference: "PAY-#{@run.id}-#{ps.id}",
          status: "pending"
        )
      end

      # Force-reload the association so batch.lines reflects the rows we just created
      # (destroy_all had cached it as empty).
      batch.lines.reload
      batch
    end
  end
end
