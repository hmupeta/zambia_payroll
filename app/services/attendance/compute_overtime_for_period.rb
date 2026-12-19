module Attendance
  class ComputeOvertimeForPeriod
    # Returns total overtime hours (BigDecimal) for the given employee and payroll period.
    def self.call(employee:, period_year:, period_month:)
      AttendanceEntry
        .where(employee_id: employee.id)
        .for_period(period_year, period_month)
        .sum(:overtime_hours)
        .to_d
    end
  end
end
