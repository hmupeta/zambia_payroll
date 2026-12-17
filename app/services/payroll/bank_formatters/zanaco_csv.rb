require "csv"

module Payroll
  module BankFormatters
    class ZanacoCsv
      def self.call(payslips, _tenant = nil)
        CSV.generate(headers: true) do |csv|
          csv << ["Beneficiary Name", "Account Number", "Branch", "Amount", "Narrative"]
          payslips.each do |payslip|
            emp = payslip.employee
            csv << [
              payslip.employee_name,
              emp.bank_account_number,
              emp.bank_branch,
              payslip.net_pay.to_f.round(2),
              "Salary #{payslip.payroll_run.period_year}-#{payslip.payroll_run.period_month.to_s.rjust(2, '0')}"
            ]
          end
        end
      end
    end
  end
end
