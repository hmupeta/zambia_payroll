require "csv"

module Payroll
  module BankFormatters
    class FnbCsv
      ZAMBIA_UNIVERSAL_BRANCH = "260006"

      def self.call(payslips, _tenant = nil)
        CSV.generate(headers: true) do |csv|
          csv << ["Own Account", "Recipient Name", "Recipient Account", "Branch Code", "Account Type", "Amount", "Reference"]
          payslips.each do |payslip|
            emp = payslip.employee
            acct = emp.bank_account_number.to_s
            acct = "'#{acct}" if acct.start_with?("0")

            csv << [
              "0000000000",
              payslip.employee_name,
              acct,
              ZAMBIA_UNIVERSAL_BRANCH,
              "Current",
              payslip.net_pay.to_f.round(2),
              "PAY-#{payslip.payroll_run_id}-#{payslip.id}"
            ]
          end
        end
      end
    end
  end
end
