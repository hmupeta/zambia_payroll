require "test_helper"

class Payroll::PersistenceTest < ActiveSupport::TestCase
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

  test "payslip captures the full Result and trace as an immutable snapshot" do
    employee = Employee.create!(
      first_name: "Chanda", last_name: "Mwape",
      nrc: "111111/11/1", tpin: "T1", napsa_number: "N1", nhima_number: "H1",
      basic_salary: 12_000, housing_allowance: 3_000,
      hire_date: Date.new(2024, 1, 15),
      date_of_birth: Date.new(1990, 1, 1) # <--- Added
    )
    run = PayrollRun.create!(period_year: 2026, period_month: 1)

    result = Payroll::CalculateStatutoryDeductions.call(employee)
    payslip = Payslip.from_result!(payroll_run: run, employee: employee, result: result)

    assert_equal BigDecimal("15000.0"),  payslip.gross_pay
    assert_equal BigDecimal("2898.50"),  payslip.paye
    assert_equal BigDecimal("11231.50"), payslip.net_pay
    assert_equal "Chanda Mwape",         payslip.employee_name
    assert_equal "calculated",           payslip.status

    # Trace is persisted with the band breakdown
    assert_equal 4, payslip.trace["paye_lines"].size
    assert_equal "napsa_before_paye; nhima_after_paye", payslip.trace["deduction_order"]
    assert_equal "37236.0",             payslip.trace["napsa_ceiling"].to_s
  end

  test "payslip name is frozen even if employee is renamed later" do
    employee = Employee.create!(
      first_name: "Chanda", last_name: "Mwape",
      nrc: "222222/22/2", tpin: "T2", napsa_number: "N2", nhima_number: "H2",
      basic_salary: 10_000, hire_date: Date.new(2024, 1, 15),
      date_of_birth: Date.new(1990, 1, 1) # <--- Added
    )
    run = PayrollRun.create!(period_year: 2026, period_month: 2)

    result = Payroll::CalculateStatutoryDeductions.call(employee)
    payslip = Payslip.from_result!(payroll_run: run, employee: employee, result: result)

    employee.update!(last_name: "Mwanza")

    assert_equal "Chanda Mwape", payslip.reload.employee_name
  end

  test "payslip is unique per payroll run and employee" do
    employee = Employee.create!(
      first_name: "A", last_name: "B", nrc: "333333/33/3",
      tpin: "T3", napsa_number: "N3", nhima_number: "H3",
      basic_salary: 5_000, hire_date: Date.new(2024, 1, 1),
      date_of_birth: Date.new(1990, 1, 1) # <--- Added
    )
    run = PayrollRun.create!(period_year: 2026, period_month: 3)

    result = Payroll::CalculateStatutoryDeductions.call(employee)
    Payslip.from_result!(payroll_run: run, employee: employee, result: result)

    assert_raises(ActiveRecord::RecordInvalid) do
      Payslip.from_result!(payroll_run: run, employee: employee, result: result)
    end
  end

  test "recompute_totals! rolls up all payslip amounts" do
    employee = Employee.create!(
      first_name: "A", last_name: "B", nrc: "444444/44/4",
      tpin: "T4", napsa_number: "N4", nhima_number: "H4",
      basic_salary: 12_000, housing_allowance: 3_000,
      hire_date: Date.new(2024, 1, 1),
      date_of_birth: Date.new(1990, 1, 1) # <--- Added
    )
    run = PayrollRun.create!(period_year: 2026, period_month: 4)

    result = Payroll::CalculateStatutoryDeductions.call(employee)
    Payslip.from_result!(payroll_run: run, employee: employee, result: result)
    run.recompute_totals!

    assert_equal BigDecimal("15000.0"), run.reload.total_gross
    assert_equal BigDecimal("2898.50"), run.total_paye
    assert_equal BigDecimal("11231.50"), run.total_net
  end

  test "locked payroll run makes payslips readonly" do
    employee = Employee.create!(
      first_name: "A", last_name: "B", nrc: "555555/55/5",
      tpin: "T5", napsa_number: "N5", nhima_number: "H5",
      basic_salary: 5_000, hire_date: Date.new(2024, 1, 1),
      date_of_birth: Date.new(1990, 1, 1) # <--- Added
    )
    run = PayrollRun.create!(period_year: 2026, period_month: 5)

    result = Payroll::CalculateStatutoryDeductions.call(employee)
    payslip = Payslip.from_result!(payroll_run: run, employee: employee, result: result)

    run.lock!

    assert_raises(ActiveRecord::ReadOnlyRecord) do
      payslip.reload.update!(net_pay: 0)
    end
  end
end