require "test_helper"

class Payroll::CalculateStatutoryDeductionsTest < ActiveSupport::TestCase
  EmployeeSnapshot = Struct.new(:gross_pay, :basic_salary, :disabled, keyword_init: true) do
    def disabled? = !!disabled
  end

  setup do
    StatutoryParameter.delete_all
    PayeBand.delete_all

    effective = Date.new(2026, 1, 1)

    {
      "napsa_employee_rate" => 0.05,
      "napsa_employer_rate" => 0.05,
      "napsa_ceiling" => 37_236,
      "nhima_employee_rate" => 0.01,
      "nhima_employer_rate" => 0.01,
      "sdl_rate" => 0.005
    }.each do |code, value|
      StatutoryParameter.create!(
        code: code,
        value: value,
        effective_from: effective
      )
    end

    [
      { band_order: 1, lower_bound: 0,    upper_bound: 5_100, rate: 0.00 },
      { band_order: 2, lower_bound: 5_100, upper_bound: 7_100, rate: 0.20 },
      { band_order: 3, lower_bound: 7_100, upper_bound: 9_200, rate: 0.30 },
      { band_order: 4, lower_bound: 9_200, upper_bound: nil,   rate: 0.37 }
    ].each do |attrs|
      PayeBand.create!(attrs.merge(effective_from: effective))
    end
  end

  test "caps NAPSA employee contribution at K1,861.80" do
    employee = EmployeeSnapshot.new(gross_pay: 40_000, basic_salary: 40_000)

    result = Payroll::CalculateStatutoryDeductions.call(employee)

    assert_equal BigDecimal("1861.80"), result.napsa_employee
  end

  test "calculates NHIMA on basic salary, not gross salary" do
    employee = EmployeeSnapshot.new(gross_pay: 15_000, basic_salary: 10_000)

    result = Payroll::CalculateStatutoryDeductions.call(employee)

    assert_equal BigDecimal("100.00"), result.nhima_employee
  end

  test "deducts NAPSA before PAYE" do
    employee = EmployeeSnapshot.new(gross_pay: 8_000, basic_salary: 8_000)

    result = Payroll::CalculateStatutoryDeductions.call(employee)

    assert_equal BigDecimal("400.00"), result.napsa_employee
    assert_equal BigDecimal("7600.00"), result.chargeable_income
    assert_equal BigDecimal("550.00"), result.paye
    assert_equal BigDecimal("6970.00"), result.net_pay
  end

  test "returns zero deductions for zero salary" do
    employee = EmployeeSnapshot.new(gross_pay: 0, basic_salary: 0)

    result = Payroll::CalculateStatutoryDeductions.call(employee)

    assert_equal BigDecimal("0.00"), result.paye
    assert_equal BigDecimal("0.00"), result.napsa_employee
    assert_equal BigDecimal("0.00"), result.nhima_employee
    assert_equal BigDecimal("0.00"), result.net_pay
  end

  test "applies disability tax credit" do
    employee = EmployeeSnapshot.new(gross_pay: 8_000, basic_salary: 8_000, disabled: true)

    result = Payroll::CalculateStatutoryDeductions.call(employee)

    # K550 PAYE - K600 credit = 0, floored at zero
    assert_equal BigDecimal("0.00"), result.paye
  end
end