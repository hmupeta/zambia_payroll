require "csv"

module Payroll
  module BankFormatters
    class StandardCharteredCsv
      def self.call(payslips, tenant = nil)
        CSV.generate(headers: true) do |csv|
          csv << ["Beneficiary Name", "Account Number", "Branch", "Amount", "Reference"]
          payslips.each do |payslip|
            emp = payslip.employee
            csv << [
              payslip.employee_name,
              emp.bank_account_number,
              emp.bank_branch,
              payslip.net_pay.to_f.round(2),
              "PAY-#{payslip.payroll_run_id}-#{payslip.id}"
            ]
          end
        end
      end
    end
  end
end
