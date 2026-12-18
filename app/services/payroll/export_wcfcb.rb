require "csv"

module Payroll
  class ExportWcfcb
    def self.call(tenant, year)
      new(tenant, year).call
    end

    def initialize(tenant, year)
      @tenant = tenant
      @year = year
    end

    def call
      run_ids = PayrollRun.where(period_year: @year, status: %w[approved locked]).pluck(:id)
      payslips = Payslip.where(payroll_run_id: run_ids).includes(:employee)

      total_gross = payslips.sum(:gross_pay).to_d
      total_wc    = payslips.sum(:wc_employer).to_d
      rate        = @tenant.wcfcb_rate.to_d

      CSV.generate(headers: true) do |csv|
        csv << ["WCFCB Annual Return"]
        csv << ["Employer", @tenant.name]
        csv << ["Employer TPIN", @tenant.tpin]
        csv << ["WCFCB Employer No", @tenant.wcfcb_employer_no]
        csv << ["Sector Code", @tenant.wcfcb_sector_code]
        csv << ["Premium Rate", "#{(rate * 100).round(3)}%"]
        csv << ["Year", @year]
        csv << []
        csv << ["Employee NRC", "Employee Name", "Gross Pay (ZMW)", "WCFCB Employer (ZMW)"]

        payslips.each do |ps|
          csv << [ps.employee.nrc, ps.employee_name, ps.gross_pay.to_f.round(2), ps.wc_employer.to_f.round(2)]
        end

        csv << ["TOTAL", "", total_gross.round(2), total_wc.round(2)]
      end
    end
  end
end
