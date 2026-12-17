require "test_helper"

class Hr::LeaveBalanceTest < ActiveSupport::TestCase
  test "computes accrued, taken, pending, available for annual leave" do
    emp = Employee.create!(
      first_name: "Balance", last_name: "Tester", nrc: "BAL-TEST-1",
      basic_salary: 6000, hire_date: Date.new(2025, 1, 1),
      date_of_birth: Date.new(1990, 1, 1)
    )
    LeaveRequest.create!(employee: emp, leave_type: "annual",
                         start_date: Date.new(2026, 2, 2), end_date: Date.new(2026, 2, 4), status: "approved")
    LeaveRequest.create!(employee: emp, leave_type: "annual",
                         start_date: Date.new(2026, 3, 2), end_date: Date.new(2026, 3, 3), status: "pending")

    bal = Hr::LeaveBalance.call(emp, as_of: Date.new(2026, 6, 1))

    assert_equal 34, bal.accrued
    assert_equal 3,  bal.taken
    assert_equal 2,  bal.pending
    assert_equal 29, bal.available
  end
end
