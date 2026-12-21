require "test_helper"

class AttendanceMissingClockOutJobTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "MCO Test", subdomain: "mco_#{SecureRandom.hex(3)}",
                              tpin: "T-MCO", napsa_employer_no: "N", nhima_employer_no: "H")
    Apartment::Tenant.switch(@tenant.subdomain) do
      PayrollSetting.current.update!(standard_working_hours_per_day: 8.0)
      @emp = Employee.create!(
        first_name: "MCO", last_name: "Tester", nrc: "MCO-#{SecureRandom.hex(3)}",
        basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1)
      )
      # Stale clocked_in from 3 days ago
      @emp.attendance_entries.create!(
        work_date: 3.days.ago.to_date, clock_in_at: 3.days.ago,
        status: "clocked_in"
      )
      # Fresh clocked_in from today — should NOT be touched
      @emp.attendance_entries.create!(
        work_date: Date.current, clock_in_at: Time.current,
        status: "clocked_in"
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "closes stale clocked_in entries, leaves today alone" do
    AttendanceMissingClockOutJob.perform_now

    Apartment::Tenant.switch(@tenant.subdomain) do
      stale = @emp.attendance_entries.find_by(work_date: 3.days.ago.to_date)
      assert_equal "missing_out", stale.status
      assert_equal BigDecimal("8.0"), stale.hours_worked.to_d
      assert_equal BigDecimal("0.0"), stale.overtime_hours.to_d

      fresh = @emp.attendance_entries.find_by(work_date: Date.current)
      assert_equal "clocked_in", fresh.status
    end
  end
end
