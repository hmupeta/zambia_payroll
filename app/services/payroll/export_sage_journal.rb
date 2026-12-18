require "csv"

module Payroll
  class ExportSageJournal
    def self.call(payroll_run, tenant)
      new(payroll_run, tenant).call
    end

    def initialize(payroll_run, tenant)
      @run = payroll_run
      @tenant = tenant
      @setting = PayrollSetting.current
    end

    def call
      raise ArgumentError, "Run must be approved & locked." unless @run.approved_or_locked?

      m = @setting.gl_map
      date = @run.payment_date || Date.new(@run.period_year, @run.period_month, -1)
      ref = "PAYROLL-#{@run.period_year}-#{@run.period_month.to_s.rjust(2, '0')}"

      sum = @run.payslips.pluck(
        Arel.sql("COALESCE(SUM(gross_pay), 0)"),
        Arel.sql("COALESCE(SUM(napsa_employee), 0)"),
        Arel.sql("COALESCE(SUM(napsa_employer), 0)"),
        Arel.sql("COALESCE(SUM(paye), 0)"),
        Arel.sql("COALESCE(SUM(nhima_employee), 0)"),
        Arel.sql("COALESCE(SUM(nhima_employer), 0)"),
        Arel.sql("COALESCE(SUM(sdl_employer), 0)"),
        Arel.sql("COALESCE(SUM(wc_employer), 0)"),
        Arel.sql("COALESCE(SUM(net_pay), 0)")
      ).first

      gross, napsa_emp, napsa_empr, paye, nhima_emp, nhima_empr, sdl, wc, net =
        sum.map { |v| v.to_d }

      rows = [
        [date, ref, m["salary_expense"],         "Salaries & Wages",                gross,       0],
        [date, ref, m["napsa_employer_expense"], "NAPSA Employer Contribution",      napsa_empr,  0],
        [date, ref, m["nhima_employer_expense"], "NHIMA Employer Contribution",      nhima_empr,  0],
        [date, ref, m["sdl_expense"],            "Skills Development Levy",          sdl,         0],
        [date, ref, m["wcfcb_expense"],          "WCFCB Premium",                    wc,          0],
        [date, ref, m["napsa_payable"],          "NAPSA Payable",                    0,           napsa_emp + napsa_empr],
        [date, ref, m["paye_payable"],           "PAYE Payable",                     0,           paye],
        [date, ref, m["nhima_payable"],          "NHIMA Payable",                    0,           nhima_emp + nhima_empr],
        [date, ref, m["sdl_payable"],            "SDL Payable",                      0,           sdl],
        [date, ref, m["wcfcb_payable"],          "WCFCB Payable",                    0,           wc],
        [date, ref, m["net_pay_clearing"],       "Net Pay Clearing",                 0,           net]
      ]

      CSV.generate(headers: true) do |csv|
        csv << ["Date", "Reference", "Account", "Description", "Debit", "Credit"]
        rows.each do |r|
          csv << [r[0], r[1], r[2], r[3], r[4].to_f.round(2), r[5].to_f.round(2)]
        end
      end
    end
  end
end
