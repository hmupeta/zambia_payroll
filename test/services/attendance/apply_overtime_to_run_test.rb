require "test_helper"

class Attendance::ApplyOvertimeToRunTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "OTR Test", subdomain: "otr_#{SecureRandom.hex(3)}",
                              tpin: "T-OTR", napsa_employer_no: "N", nhima_employer_no: "H")
    Apartment::Tenant.switch(@tenant.subdomain) do
      PayrollSetting.current.update!(
        standard_working_hours_per_day: 8.0,
        working_days_per_month: 22,
        overtime_multiplier: 1.5,
        auto_attendance_overtime: true
      )
      @emp = Employee.create!(
        first_name: "OT", last_name: "Tester", nrc: "OT-#{SecureRandom.hex(3)}",
        tpin: "T#{SecureRandom.hex(4)}", napsa_number: "N#{SecureRandom.hex(4)}",
        nhima_number: "H#{SecureRandom.hex(4)}",
        basic_salary: 10_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1)
      )
      @run = PayrollRun.create!(
        period_year: 2026, period_month: 12,
        status: "draft"
      )
      # Add attendance with 4 hours overtime
      @emp.attendance_entries.create!(
        work_date: Date.new(2026, 12, 15), clock_in_at: Time.zone.local(2026, 12, 15, 8, 0),
        clock_out_at: Time.zone.local(2026, 12, 15, 20, 0), hours_worked: 12,
        overtime_hours: 4, status: "complete"
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "returns overrides only for employees with attendance overtime" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      overrides = Attendance::ApplyOvertimeToRun.call(payroll_run: @run, tenant: @tenant)

      assert_equal 1, overrides.size
      assert overrides.key?(@emp.id)
      # 4 hours × hourly_rate(56.82) × 1.5 = ~340.91
      assert_in_delta 340.91, overrides[@emp.id].to_f, 0.5
    end
  end

  test "returns empty hash when auto_attendance_overtime is off" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      PayrollSetting.current.update!(auto_attendance_overtime: false)
      overrides = Attendance::ApplyOvertimeToRun.call(payroll_run: @run, tenant: @tenant)

      assert_empty overrides
    end
  end
end
