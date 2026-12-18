require "csv"

module Payroll
  class ExportZraP16
    def self.call(tenant, year)
      new(tenant, year).call
    end

    def initialize(tenant, year)
      @tenant = tenant
      @year = year
    end

    def call
      run_ids = PayrollRun.where(period_year: @year, status: %w[approved locked]).pluck(:id)

      rows = Payslip.joins(:employee)
                    .where(payroll_run_id: run_ids)
                    .group("employees.id, employees.nrc, employees.tpin, employees.first_name, employees.last_name")
                    .select("employees.id AS emp_id, employees.nrc, employees.tpin, employees.first_name, employees.last_name,
                             SUM(payslips.gross_pay) AS gross,
                             SUM(payslips.chargeable_income) AS chargeable,
                             SUM(payslips.paye) AS paye,
                             SUM(payslips.napsa_employee) AS napsa")

      CSV.generate(headers: true) do |csv|
        csv << [
          "Employer TPIN", "Employer Name", "Tax Year",
          "Employee TPIN", "Employee NRC", "Employee Name",
          "Gross Emoluments", "Chargeable Income",
          "NAPSA Employee Contributions", "Tax Deducted (PAYE)", "Net Tax Payable"
        ]

        rows.each do |r|
          csv << [
            @tenant.tpin, @tenant.name, @year,
            r.tpin, r.nrc, "#{r.first_name} #{r.last_name}",
            r.gross.to_f.round(2), r.chargeable.to_f.round(2),
            r.napsa.to_f.round(2), r.paye.to_f.round(2), r.paye.to_f.round(2)
          ]
        end
      end
    end
  end
end
