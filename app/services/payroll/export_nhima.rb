require "csv"

module Payroll
  class ExportNhima
    def self.call(payroll_run, tenant)
      new(payroll_run, tenant).call
    end

    def initialize(payroll_run, tenant)
      @payroll_run = payroll_run
      @tenant = tenant
    end

    def call
      CSV.generate(headers: true) do |csv|
        # NHIMA standard upload format
        csv << [
          "Employer NHIMA No", "Period", "Employee NHIMA No", "Employee NRC", 
          "Employee Name", "Basic Salary", "Employee Contribution (1%)", "Employer Contribution (1%)"
        ]

        @payroll_run.payslips.includes(:employee).each do |payslip|
          emp = payslip.employee
          csv << [
            @tenant.nhima_employer_no,
            "#{@payroll_run.period_year}-#{@payroll_run.period_month.to_s.rjust(2, '0')}",
            emp.nhima_number,
            emp.nrc,
            payslip.employee_name,
            payslip.basic_salary.to_f.round(2),
            payslip.nhima_employee.to_f.round(2),
            payslip.nhima_employer.to_f.round(2)
          ]
        end
      end
    end
  end
end