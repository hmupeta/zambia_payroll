module Attendance
  class OvertimeToMoney
    def self.call(employee:, overtime_hours:, tenant: nil)
      return BigDecimal("0") if overtime_hours.to_d <= 0

      settings = PayrollSetting.current
      hours_per_day   = settings.standard_working_hours_per_day.to_d
      working_days    = settings.working_days_per_month.to_d
      multiplier      = settings.overtime_multiplier.to_d

      return BigDecimal("0") if hours_per_day <= 0 || working_days <= 0

      hourly_rate = employee.basic_salary.to_d / (hours_per_day * working_days)
      (hourly_rate * multiplier * overtime_hours.to_d).round(2)
    end
  end
end
