require "test_helper"

class LeaveRequestTest < ActiveSupport::TestCase
  setup do
    @employee = Employee.create!(
      first_name: "Test", last_name: "Employee", nrc: "ESS-TEST-1",
      basic_salary: 5000, hire_date: Date.new(2025, 1, 1),
      date_of_birth: Date.new(1990, 1, 1)
    )
  end

  test "computes working days excluding weekends" do
    lr = LeaveRequest.new(employee: @employee, leave_type: "annual",
                          start_date: Date.new(2026, 6, 1), end_date: Date.new(2026, 6, 5))
    lr.valid?
    assert_equal 5, lr.days
  end

  test "rejects end date before start date" do
    lr = LeaveRequest.new(employee: @employee, leave_type: "annual",
                          start_date: Date.new(2026, 6, 5), end_date: Date.new(2026, 6, 1))
    refute lr.valid?
  end

  test "prevents overlapping pending/approved requests" do
    LeaveRequest.create!(employee: @employee, leave_type: "annual",
                         start_date: Date.new(2026, 7, 1), end_date: Date.new(2026, 7, 3), status: "pending")
    overlap = LeaveRequest.new(employee: @employee, leave_type: "annual",
                               start_date: Date.new(2026, 7, 3), end_date: Date.new(2026, 7, 6))
    refute overlap.valid?
    assert overlap.errors[:base].any?
  end
end
