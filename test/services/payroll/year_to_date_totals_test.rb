require "test_helper"

class Payroll::YearToDateTotalsTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "YTD Test", subdomain: "ytd_#{SecureRandom.hex(3)}",
                              tpin: "T-YTD", napsa_employer_no: "N", nhima_employer_no: "H")
    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(
        first_name: "YTD", last_name: "Tester", nrc: "YTD-#{SecureRandom.hex(3)}",
        basic_salary: 10_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1)
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  def make_payslip(run, attrs)
    defaults = {
      employee: @emp, employee_name: "YTD Tester", status: "calculated",
      gross_pay: 12_000, basic_salary: 10_000, overtime: 0,
      housing_allowance: 1_500, transport_allowance: 500, other_allowances: 0, bonus: 0,
      napsa_insurable_earnings: 12_000, napsa_employee: 600, napsa_employer: 600,
      chargeable_income: 11_400, paye: 1_844, nhima_employee: 100, nhima_employer: 100,
      sdl_employer: 60, wc_employer: 60, net_pay: 9_456, trace: {}
    }
    Payslip.create!(defaults.merge(payroll_run: run).merge(attrs))
  end

  test "sums payslips from approved runs up to current period in same year" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      r1 = PayrollRun.create!(period_year: 2026, period_month: 1, status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current)
      make_payslip(r1, {})
      r2 = PayrollRun.create!(period_year: 2026, period_month: 2, status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current)
      make_payslip(r2, {})
      r3 = PayrollRun.create!(period_year: 2026, period_month: 3, status: "pending_approval", submitted_at: Time.current)
      ps3 = make_payslip(r3, { gross_pay: 13_000, overtime: 1_000, napsa_employee: 650, napsa_employer: 650, chargeable_income: 12_350, paye: 2_195.50, sdl_employer: 65, wc_employer: 65, net_pay: 10_054.50 })

      ytd = Payroll::YearToDateTotals.call(ps3)

      assert_equal BigDecimal("37000"),   ytd[:gross_pay]
      assert_equal BigDecimal("30000"),   ytd[:basic_salary]
      assert_equal BigDecimal("4500"),    ytd[:housing_allowance]
      assert_equal BigDecimal("1500"),    ytd[:transport_allowance]
      assert_equal BigDecimal("1000"),    ytd[:overtime]
      assert_equal BigDecimal("1850"),    ytd[:napsa_employee]
      assert_equal BigDecimal("5883.5"),  ytd[:paye]
      assert_equal BigDecimal("28966.5"), ytd[:net_pay]
    end
  end

  test "ignores runs from prior years" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      r_prev = PayrollRun.create!(period_year: 2025, period_month: 12, status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current)
      make_payslip(r_prev, {})
      r = PayrollRun.create!(period_year: 2026, period_month: 1, status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current)
      ps = make_payslip(r, { gross_pay: 10_000, basic_salary: 10_000, housing_allowance: 0, transport_allowance: 0, napsa_employee: 500, napsa_employer: 500, chargeable_income: 9_500, paye: 1_190, nhima_employee: 100, nhima_employer: 100, sdl_employer: 50, wc_employer: 50, net_pay: 8_210 })

      ytd = Payroll::YearToDateTotals.call(ps)

      assert_equal BigDecimal("10000"), ytd[:gross_pay], "Prior year should not contribute"
    end
  end

  test "payslip created via from_result! snapshots allowances" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      emp = Employee.create!(
        first_name: "Snap", last_name: "Test", nrc: "SNAP-#{SecureRandom.hex(3)}",
        basic_salary: 8_000, housing_allowance: 2_000, transport_allowance: 800, other_allowances: 500, bonus: 1_200,
        hire_date: Date.new(2024, 1, 1), date_of_birth: Date.new(1990, 1, 1)
      )
      run = PayrollRun.create!(period_year: 2026, period_month: 12, status: "processing")
      # Build a minimal Result object
      res = Data.define(:gross_pay, :basic_salary, :overtime_used, :napsa_insurable_earnings,
                        :napsa_employee, :napsa_employer, :chargeable_income, :paye,
                        :nhima_employee, :nhima_employer, :sdl_employer, :net_pay, :trace).new(
        gross_pay: 12_500, basic_salary: 8_000, overtime_used: 0,
        napsa_insurable_earnings: 12_500, napsa_employee: 625, napsa_employer: 625,
        chargeable_income: 11_875, paye: 2_025,
        nhima_employee: 80, nhima_employer: 80, sdl_employer: 62.5, net_pay: 9_770, trace: {}
      )
      ps = Payslip.from_result!(payroll_run: run, employee: emp, result: res)

      assert_equal BigDecimal("2000"), ps.housing_allowance.to_d
      assert_equal BigDecimal("800"),  ps.transport_allowance.to_d
      assert_equal BigDecimal("500"),  ps.other_allowances.to_d
      assert_equal BigDecimal("1200"), ps.bonus.to_d
    end
  end
end
