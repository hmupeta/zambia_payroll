require "csv"

module Payroll
  class ExportZraPaye
    def self.call(payroll_run, tenant)
      new(payroll_run, tenant).call
    end

    def initialize(payroll_run, tenant)
      @payroll_run = payroll_run
      @tenant = tenant
    end

    def call
      CSV.generate(headers: true) do |csv|
        # Header row (simplified ITF/P16 structure)
        csv << [
          "Employer TPIN", "Period", "Employee TPIN", "Employee NRC", 
          "Employee Name", "Gross Pay", "Chargeable Income", "PAYE Deducted"
        ]

        @payroll_run.payslips.includes(:employee).each do |payslip|
          emp = payslip.employee
          csv << [
            @tenant.tpin,
            "#{@payroll_run.period_year}-#{@payroll_run.period_month.to_s.rjust(2, '0')}",
            emp.tpin,
            emp.nrc,
            payslip.employee_name,
            payslip.gross_pay.to_f.round(2),
            payslip.chargeable_income.to_f.round(2),
            payslip.paye.to_f.round(2)
          ]
        end
      end
    end
  end
end