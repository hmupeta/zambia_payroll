module Attendance
  class ApplyOvertimeToRun
    # Called from PayrollRunJob before creating payslips.
    # Returns a Hash { employee_id => overtime_money_override } for employees
    # that have attendance overtime hours for this run's period.
    #
    # Employees with no attendance overtime hours are omitted from the hash,
    # so the engine falls back to their manual employee.overtime field.
    def self.call(payroll_run:, tenant: nil)
      settings = PayrollSetting.current
      return {} unless settings.auto_attendance_overtime?

      employees = Employee.ready_for_payroll.to_a
      overrides = {}

      employees.each do |emp|
        hours = Attendance::ComputeOvertimeForPeriod.call(
          employee: emp,
          period_year: payroll_run.period_year,
          period_month: payroll_run.period_month
        )
        next if hours <= 0

        money = Attendance::OvertimeToMoney.call(employee: emp, overtime_hours: hours, tenant: tenant)
        overrides[emp.id] = money
      end

      overrides
    end
  end
end
