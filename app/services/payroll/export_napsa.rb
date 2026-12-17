require "csv"

module Payroll
  class ExportNapsa
    HEADERS = [
      "Account Number", "Year", "Month", "SSN", "NRC",
      "Surname", "First Name", "Other Names",
      "Date of Birth (DDMMYYYY)", "Gross Pay",
      "Employee Share", "Employer Share"
    ].freeze

    def self.call(payroll_run, tenant)
      new(payroll_run, tenant).call
    end

    def initialize(payroll_run, tenant)
      @payroll_run = payroll_run
      @tenant = tenant
    end

    def call
      CSV.generate(headers: true) do |csv|
        csv << HEADERS

        @payroll_run.payslips.includes(:employee).each do |payslip|
          emp = payslip.employee
          names = emp.first_name.split(" ", 2)
          surname = emp.last_name
          first_name = names[0]
          other_names = names[1] || ""

          csv << [
            @tenant.napsa_employer_no,
            @payroll_run.period_year,
            @payroll_run.period_month.to_s.rjust(2, '0'),
            emp.napsa_number,
            emp.nrc,
            surname,
            first_name,
            other_names,
            emp.date_of_birth.strftime("%d%m%Y"),
            payslip.napsa_insurable_earnings.to_f.round(2),
            payslip.napsa_employee.to_f.round(2),
            payslip.napsa_employer.to_f.round(2)
          ]
        end
      end
    end
  end
end
