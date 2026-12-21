module Payroll
  # Year-to-date sums for every payslip money category, as of a given payslip.
  # Includes the current run's payslip (even if pending approval) plus all
  # approved/locked runs in the same tax year up to the current period.
  class YearToDateTotals
    CATEGORIES = %i[
      gross_pay basic_salary housing_allowance transport_allowance other_allowances overtime bonus
      napsa_employee napsa_employer paye
      nhima_employee nhima_employer
      sdl_employer wc_employer net_pay
    ].freeze

    def self.call(payslip)
      new(payslip).call
    end

    def initialize(payslip)
      @payslip = payslip
      @run = payslip.payroll_run
      @employee_id = payslip.employee_id
    end

    def call
      run_ids = PayrollRun.where(period_year: @run.period_year)
                          .where("period_month <= ?", @run.period_month)
                          .where(status: %w[approved locked])
                          .pluck(:id)
      run_ids << @run.id unless run_ids.include?(@run.id)

      totals = CATEGORIES.index_with { BigDecimal("0") }
      return totals if run_ids.empty?

      Payslip.where(employee_id: @employee_id, payroll_run_id: run_ids).find_each do |ps|
        CATEGORIES.each do |cat|
          value = ps.public_send(cat)
          totals[cat] += value.to_d if value.present?
        end
      end

      totals
    end
  end
end
