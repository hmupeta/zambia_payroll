require "csv"

module Payroll
  module BankFormatters
    class GenericCsv
      def self.call(payslips, _tenant = nil)
        CSV.generate(headers: true) do |csv|
          csv << ["Beneficiary Name", "Bank Name", "Branch", "Account Number", "Amount (ZMW)", "Reference"]
          payslips.each do |payslip|
            emp = payslip.employee
            csv << [
              payslip.employee_name,
              emp.bank_name,
              emp.bank_branch,
              emp.bank_account_number,
              payslip.net_pay.to_f.round(2),
              "PAY-#{payslip.payroll_run_id}-#{payslip.id}"
            ]
          end
        end
      end
    end
  end
end
