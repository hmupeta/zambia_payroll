require "test_helper"

class Payroll::EndToEndTest < ActiveSupport::TestCase
  setup do
    StatutoryParameter.delete_all
    PayeBand.delete_all

    effective = Date.new(2026, 1, 1)
    {
      "napsa_employee_rate" => 0.05, "napsa_employer_rate" => 0.05, "napsa_ceiling" => 37_236,
      "nhima_employee_rate" => 0.01, "nhima_employer_rate" => 0.01, "sdl_rate" => 0.005
    }.each do |code, value|
      StatutoryParameter.create!(code: code, value: value, effective_from: effective)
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

  test "engine runs end-to-end against a persisted Employee" do
    employee = Employee.create!(
      first_name: "Chanda", last_name: "Mwape",
      nrc: "123456/78/9", tpin: "1000000000",
      napsa_number: "NAPSA-001", nhima_number: "NHIMA-001",
      basic_salary: 12_000, housing_allowance: 3_000,
      hire_date: Date.new(2024, 1, 15),
      date_of_birth: Date.new(1990, 1, 1) # <--- Added
    )

    result = Payroll::CalculateStatutoryDeductions.call(employee)

    assert_equal BigDecimal("15000.0"),   result.gross_pay
    assert_equal BigDecimal("750.0"),     result.napsa_employee
    assert_equal BigDecimal("120.0"),     result.nhima_employee   # 1% of basic (12,000), not gross
    assert_equal BigDecimal("2898.50"),   result.paye             # progressive across all four bands
    assert_equal BigDecimal("11231.50"),  result.net_pay
  end

  test "ready_for_payroll excludes employees missing statutory identifiers" do
    ready = Employee.create!(
      first_name: "A", last_name: "B", nrc: "111", tpin: "T1",
      napsa_number: "N1", nhima_number: "H1",
      basic_salary: 5_000, hire_date: Date.new(2024, 1, 1),
      date_of_birth: Date.new(1990, 1, 1) # <--- Added
    )
    pending = Employee.create!(
      first_name: "C", last_name: "D", nrc: "222",
      basic_salary: 5_000, hire_date: Date.new(2024, 1, 1),
      date_of_birth: Date.new(1990, 1, 1) # <--- Added
    )

    assert_includes Employee.ready_for_payroll, ready
    refute_includes Employee.ready_for_payroll, pending
  end
end