require "csv"

module Payroll
  module BankFormatters
    class AbsaCsv
      def self.call(payslips, _tenant = nil)
        CSV.generate(headers: true) do |csv|
          csv << ["Beneficiary Code", "Beneficiary Name", "Account Number", "Branch Code", "Amount", "Reference"]
          payslips.each do |payslip|
            emp = payslip.employee
            csv << [
              emp.id.to_s,
              payslip.employee_name,
              emp.bank_account_number,
              emp.bank_branch.presence || "000000",
              payslip.net_pay.to_f.round(2),
              "Salary #{payslip.payroll_run.period_year}-#{payslip.payroll_run.period_month}"
            ]
          end
        end
      end
    end
  end
end
