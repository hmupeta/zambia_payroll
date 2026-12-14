module Hr
  class CalculateLeaveAndSeverance
    Result = Data.define(
      :months_of_service,
      :completed_years,
      :leave_accrued_days,
      :severance_25_percent,
      :medical_termination_payout,
      :basic_salary
    )

    def self.call(employee, as_of: Date.current)
      new(employee, as_of).call
    end

    def initialize(employee, as_of)
      @employee = employee
      @as_of = as_of
    end

    def call
      start_date = @employee.hire_date

      months = completed_months(start_date, @as_of)
      completed_years = months / 12

      basic = @employee.basic_salary.to_d

      # Employment Code Act 2019 Section 36: minimum 2 days per month
      leave_days = months * 2

      # Section 54: minimum 25% of basic pay earned during the contract period
      severance_25 = (basic * months * BigDecimal("0.25")).round(2)

      # Medical termination: 3 months' basic pay per completed year of service
      medical_payout = (basic * 3 * completed_years).round(2)

      Result.new(
        months_of_service: months,
        completed_years: completed_years,
        leave_accrued_days: leave_days,
        severance_25_percent: severance_25,
        medical_termination_payout: medical_payout,
        basic_salary: basic
      )
    end

    private

    # Count whole calendar months between two dates.
    # Jan 1 2025 -> Jan 1 2026 => 12 months.
    def completed_months(from, to)
      return 0 if to <= from

      months = (to.year - from.year) * 12 + (to.month - from.month)
      # If the day-of-month hasn't reached the hire day yet, the last month isn't complete.
      months -= 1 if to.day < from.day
      [months, 0].max
    end
  end
end
