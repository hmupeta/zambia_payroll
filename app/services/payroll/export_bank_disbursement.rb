require "csv"

module Payroll
  class ExportBankDisbursement
    def self.call(payroll_run, tenant)
      new(payroll_run, tenant).call
    end

    def initialize(payroll_run, tenant)
      @payroll_run = payroll_run
      @tenant = tenant
    end

    def call
      CSV.generate(headers: true) do |csv|
        csv << [
          "Beneficiary Name",
          "Bank Name",
          "Branch",
          "Account Number",
          "Amount (ZMW)",
          "Narrative",
          "Employee NRC"
        ]

        @payroll_run.payslips.includes(:employee).each do |payslip|
          emp = payslip.employee
          csv << [
            payslip.employee_name,
            emp.bank_name,
            emp.bank_branch,
            emp.bank_account_number,
            payslip.net_pay.to_f.round(2),
            "Salary #{@payroll_run.period_year}-#{@payroll_run.period_month.to_s.rjust(2, '0')}",
            emp.nrc
          ]
        end
      end
    end
  end
end
