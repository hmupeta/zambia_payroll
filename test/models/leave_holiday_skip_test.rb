require "test_helper"

class LeaveHolidaySkipTest < ActiveSupport::TestCase
  setup do
    @employee = Employee.create!(
      first_name: "Holiday", last_name: "Tester", nrc: "HLD-#{SecureRandom.hex(3)}",
      basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
      date_of_birth: Date.new(1990, 1, 1)
    )
    PublicHoliday.find_or_create_by!(country_code: "ZM", holiday_date: Date.new(2099, 12, 25)) do |h|
      h.name = "Test Christmas 2099"
    end
    PayrollSetting.current.update!(skip_public_holidays_for_leave: true)
  end

  teardown do
    PublicHoliday.where(country_code: "ZM", holiday_date: Date.new(2099, 12, 25)).delete_all
  end

  test "leave days exclude public holidays on weekdays" do
    # Dec 21 2099 is Monday, Dec 25 2099 is Friday (Christmas — holiday)
    # Dec 21-25 = 5 weekdays, but 25th is a holiday → 4 days
    lr = LeaveRequest.new(employee: @employee, leave_type: "annual",
                          start_date: Date.new(2099, 12, 21), end_date: Date.new(2099, 12, 25))
    lr.valid?
    assert_equal 4, lr.days
  end

  test "leave days include public holidays when setting is off" do
    PayrollSetting.current.update!(skip_public_holidays_for_leave: false)
    lr = LeaveRequest.new(employee: @employee, leave_type: "annual",
                          start_date: Date.new(2099, 12, 21), end_date: Date.new(2099, 12, 25))
    lr.valid?
    assert_equal 5, lr.days
  end
end
