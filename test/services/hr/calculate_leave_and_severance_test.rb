require "test_helper"

class Hr::CalculateLeaveAndSeveranceTest < ActiveSupport::TestCase
  EmployeeStub = Struct.new(:hire_date, :basic_salary, keyword_init: true)

  test "accrues 2 days annual leave per month of service" do
    emp = EmployeeStub.new(hire_date: Date.new(2025, 1, 1), basic_salary: 10_000)
    res = Hr::CalculateLeaveAndSeverance.call(emp, as_of: Date.new(2026, 1, 1))

    assert_equal 12, res.months_of_service
    assert_equal 24, res.leave_accrued_days
    assert_equal 1, res.completed_years
  end

  test "calculates 25% severance and 3-month-per-year medical payout" do
    emp = EmployeeStub.new(hire_date: Date.new(2024, 1, 1), basic_salary: 10_000)
    res = Hr::CalculateLeaveAndSeverance.call(emp, as_of: Date.new(2026, 1, 1))

    assert_equal 2, res.completed_years
    assert_equal BigDecimal("60000.0"), res.severance_25_percent
    assert_equal BigDecimal("60000.0"), res.medical_termination_payout
  end
end
