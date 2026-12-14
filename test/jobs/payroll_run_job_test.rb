require "test_helper"

class PayrollRunJobTest < ActiveSupport::TestCase
  # Provisioning runs DDL (CREATE SCHEMA, migrations) that is incompatible
  # with Rails' wrapping test transaction — the after_create_commit callback
  # never fires inside one, and any DDL failure poisons the connection,
  # producing PG::InFailedSqlTransaction on every subsequent statement.
  # Disable transactional wrapping and clean up explicitly in teardown.
  self.use_transactional_tests = false

  setup do
    # Proactively clean up anything a previous (possibly failed) run left behind.
    %w[jobtest_alpha jobtest_beta].each do |sub|
      begin
        Apartment::Tenant.drop(sub)
      rescue StandardError
        # schema may not exist; ignore
      end
      Tenant.find_by(subdomain: sub)&.destroy
    end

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

    @tenant_a = Tenant.create!(name: "Alpha", subdomain: "jobtest_alpha",
                               tpin: "T-A", napsa_employer_no: "N-A", nhima_employer_no: "H-A")
    @tenant_b = Tenant.create!(name: "Beta",  subdomain: "jobtest_beta",
                               tpin: "T-B", napsa_employer_no: "N-B", nhima_employer_no: "H-B")

    # Sanity check: provisioning must have committed and created the
    # employees table. If this raises, the provisioning callback failed —
    # look at log/test.log for "[Tenant] Failed to provision" for the cause.
    Apartment::Tenant.switch(@tenant_a.subdomain) do
      unless ActiveRecord::Base.connection.table_exists?(:employees)
        raise "Provisioning did not create 'employees' table in jobtest_alpha. " \
              "Check log/test.log for '[Tenant] Failed to provision'."
      end
    end
  end

  teardown do
    [@tenant_a, @tenant_b].compact.each do |t|
      next if t.subdomain.blank?
      begin
        Apartment::Tenant.drop(t.subdomain)
      rescue StandardError => e
        Rails.logger.warn(
          "[PayrollRunJobTest teardown] drop #{t.subdomain}: #{e.class}: #{e.message}"
        )
      end
      t.destroy
    end
  end

  test "processes a payroll run inside the tenant schema and writes payslips" do
    run_id = nil
    employee_id = nil

    Apartment::Tenant.switch(@tenant_a.subdomain) do
      employee = Employee.create!(
        first_name: "Chanda", last_name: "Mwape", nrc: "A1",
        tpin: "T1", napsa_number: "N1", nhima_number: "H1",
        basic_salary: 12_000, housing_allowance: 3_000,
        hire_date: Date.new(2024, 1, 15),
        date_of_birth: Date.new(1990, 1, 1) # <--- Added
      )
      run = PayrollRun.create!(period_year: 2026, period_month: 1)
      run_id = run.id
      employee_id = employee.id
    end

    PayrollRunJob.perform_now(@tenant_a.subdomain, run_id)

    Apartment::Tenant.switch(@tenant_a.subdomain) do
      run = PayrollRun.find(run_id)
      assert_equal 'completed', run.status
      assert_not_nil run.processed_at
      assert_equal 1, run.payslips.count

      payslip = run.payslips.first
      assert_equal employee_id, payslip.employee_id
      assert_equal BigDecimal("15000.0"),  payslip.gross_pay
      assert_equal BigDecimal("2898.50"),  payslip.paye
      assert_equal BigDecimal("11231.50"), payslip.net_pay
      assert_equal BigDecimal("15000.0"),  run.total_gross
      assert_equal BigDecimal("11231.50"), run.total_net
    end
  end

  test "does not leak payslips into other tenant schemas" do
    run_a_id = nil
    run_b_id = nil

    Apartment::Tenant.switch(@tenant_a.subdomain) do
      Employee.create!(
        first_name: "Alice", last_name: "A", nrc: "A2",
        tpin: "T-A2", napsa_number: "N-A2", nhima_number: "H-A2",
        basic_salary: 10_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1) # <--- Added
      )
      run_a_id = PayrollRun.create!(period_year: 2026, period_month: 2).id
    end

    Apartment::Tenant.switch(@tenant_b.subdomain) do
      Employee.create!(
        first_name: "Bob", last_name: "B", nrc: "B2",
        tpin: "T-B2", napsa_number: "N-B2", nhima_number: "H-B2",
        basic_salary: 8_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1) # <--- Added
      )
      run_b_id = PayrollRun.create!(period_year: 2026, period_month: 2).id
    end

    PayrollRunJob.perform_now(@tenant_a.subdomain, run_a_id)

    Apartment::Tenant.switch(@tenant_a.subdomain) do
      assert_equal 1, PayrollRun.find(run_a_id).payslips.count
    end
    Apartment::Tenant.switch(@tenant_b.subdomain) do
      assert_equal 0, PayrollRun.find(run_b_id).payslips.count
    end
  end

  test "is idempotent — a second run does not create duplicate payslips" do
    run_id = nil
    Apartment::Tenant.switch(@tenant_a.subdomain) do
      Employee.create!(
        first_name: "C", last_name: "C", nrc: "A3",
        tpin: "T3", napsa_number: "N3", nhima_number: "H3",
        basic_salary: 10_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1) # <--- Added
      )
      run_id = PayrollRun.create!(period_year: 2026, period_month: 3).id
    end

    PayrollRunJob.perform_now(@tenant_a.subdomain, run_id)

    Apartment::Tenant.switch(@tenant_a.subdomain) do
      run = PayrollRun.find(run_id)
      run.update!(status: 'processing')  # simulate a re-run after retry
    end

    PayrollRunJob.perform_now(@tenant_a.subdomain, run_id)

    Apartment::Tenant.switch(@tenant_a.subdomain) do
      assert_equal 1, PayrollRun.find(run_id).payslips.count
    end
  end

  test "one employee failure does not prevent other payslips" do
    run_id = nil
    bad_id = nil

    Apartment::Tenant.switch(@tenant_a.subdomain) do
      Employee.create!(
        first_name: "Good", last_name: "G", nrc: "A4",
        tpin: "T4", napsa_number: "N4", nhima_number: "H4",
        basic_salary: 10_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1) # <--- Added
      )
      bad = Employee.create!(
        first_name: "Bad", last_name: "B", nrc: "A5",
        tpin: "T5", napsa_number: "N5", nhima_number: "H5",
        basic_salary: 10_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1) # <--- Added
      )
      bad_id = bad.id
      run_id = PayrollRun.create!(period_year: 2026, period_month: 4).id
    end

    # Stub: raise only for the "bad" employee
    original = Payroll::CalculateStatutoryDeductions.method(:call)
    Payroll::CalculateStatutoryDeductions.define_singleton_method(:call) do |employee, **opts|
      raise "simulated failure" if employee.id == bad_id
      original.call(employee, **opts)
    end

    begin
      PayrollRunJob.perform_now(@tenant_a.subdomain, run_id)
    ensure
      Payroll::CalculateStatutoryDeductions.define_singleton_method(:call, original)
    end

    Apartment::Tenant.switch(@tenant_a.subdomain) do
      run = PayrollRun.find(run_id)
      assert_equal 'failed', run.status
      assert_equal 1, run.payslips.count
      assert_equal 1, run.payslips.count { |p| p.status == 'calculated' }
    end
  end
end