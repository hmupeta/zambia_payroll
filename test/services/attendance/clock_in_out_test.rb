require "test_helper"

class Attendance::ClockInOutTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "ATT Test", subdomain: "att_#{SecureRandom.hex(3)}",
                              tpin: "T-ATT", napsa_employer_no: "N", nhima_employer_no: "H")
    Apartment::Tenant.switch(@tenant.subdomain) do
      PayrollSetting.current.update!(
        standard_working_hours_per_day: 8.0,
        working_days_per_month: 22,
        overtime_multiplier: 1.5
      )
      @emp = Employee.create!(
        first_name: "Att", last_name: "Tester", nrc: "ATT-#{SecureRandom.hex(3)}",
        basic_salary: 10_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1)
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "clock in succeeds on first entry for the day" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      res = Attendance::ClockIn.call(employee: @emp)

      assert res.success
      entry = res.entry
      assert_equal Date.current, entry.work_date
      assert_equal "clocked_in", entry.status
    end
  end

  test "second clock in on same day fails" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      Attendance::ClockIn.call(employee: @emp)
      res = Attendance::ClockIn.call(employee: @emp)

      refute res.success
      assert_match(/Already clocked in/, res.error)
    end
  end

  test "clock out computes hours + overtime correctly" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      # Simulate clock in 10 hours ago
      @emp.attendance_entries.create!(
        work_date: Date.current,
        clock_in_at: 10.hours.ago,
        status: "clocked_in"
      )

      res = Attendance::ClockOut.call(employee: @emp)

      assert res.success
      entry = res.entry
      assert_equal "complete", entry.status
      assert_in_delta 10.0, entry.hours_worked.to_f, 0.1
      assert_in_delta 2.0, entry.overtime_hours.to_f, 0.1
    end
  end

  test "overtime to money uses hourly rate × multiplier" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      # basic 10,000 / (8 × 22) = 56.818.../hour
      # overtime 2 hours × 1.5 multiplier = 170.45
      money = Attendance::OvertimeToMoney.call(employee: @emp, overtime_hours: 2)

      assert_in_delta 170.45, money.to_f, 0.01
    end
  end

  test "compute_overtime_for_period sums the month" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp.attendance_entries.create!(
        work_date: Date.new(2026, 12, 1), clock_in_at: 10.hours.ago,
        clock_out_at: 1.minute.ago, hours_worked: 10, overtime_hours: 2, status: "complete"
      )
      @emp.attendance_entries.create!(
        work_date: Date.new(2026, 12, 2), clock_in_at: 9.hours.ago,
        clock_out_at: 1.minute.ago, hours_worked: 9, overtime_hours: 1, status: "complete"
      )

      hours = Attendance::ComputeOvertimeForPeriod.call(employee: @emp, period_year: 2026, period_month: 12)
      assert_equal BigDecimal("3.0"), hours
    end
  end
end
