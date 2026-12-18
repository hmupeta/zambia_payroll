require "digest"

module Payroll
  class DisbursementBatchBuilder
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
      raise ArgumentError, "No employees found for bank '#{@bank_key}'." if payslips.blank?

      filename = "#{@bank_key.upcase}_SALARY_#{@run.period_year}_#{@run.period_month.to_s.rjust(2, '0')}.csv"

      batch = existing || DisbursementBatch.new(
        payroll_run: @run,
        bank_key: @bank_key,
        filename: filename
      )

      batch.assign_attributes(
        filename: filename,
        status: "generated",
        generated_at: Time.current,
        total_amount: payslips.sum { |ps| ps.net_pay.to_d },
        line_count: payslips.size
      )
      batch.save!

      batch.lines.destroy_all
      payslips.each do |ps|
        DisbursementLine.create!(
          disbursement_batch: batch,
          payslip: ps,
          beneficiary_name: ps.employee_name,
          account_number: ps.employee.bank_account_number,
          bank_name: ps.employee.bank_name,
          amount: ps.net_pay,
          reference: "PAY-#{@run.id}-#{ps.id}",
          status: "pending"
        )
      end

      batch
    end
  end
end
