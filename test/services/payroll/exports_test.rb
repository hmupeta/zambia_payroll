require "test_helper"
require "csv"

class Payroll::ExportsTest < ActiveSupport::TestCase
  # Tenant provisioning runs DDL (CREATE SCHEMA + migrations), which cannot run
  # inside Rails' wrapping test transaction. Disable transactions and clean up explicitly.
  self.use_transactional_tests = false

  setup do
    # Clean up any leftover schema/tenant from a previous failed run
    begin
      Apartment::Tenant.drop("export_test_acme")
    rescue StandardError
      # schema may not exist
    end
    Tenant.find_by(subdomain: "export_test_acme")&.destroy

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
      { band_order: 1, lower_bound: 0,     upper_bound: 5_100, rate: 0.00 },
      { band_order: 2, lower_bound: 5_100, upper_bound: 7_100, rate: 0.20 },
      { band_order: 3, lower_bound: 7_100, upper_bound: 9_200, rate: 0.30 },
      { band_order: 4, lower_bound: 9_200, upper_bound: nil,   rate: 0.37 }
    ].each do |attrs|
      PayeBand.create!(attrs.merge(effective_from: effective))
    end

    @tenant = Tenant.create!(
      name: "Acme Export Test",
      subdomain: "export_test_acme",
      tpin: "1000000001",
      napsa_employer_no: "NAPSA-EMP-1",
      nhima_employer_no: "NHIMA-EMP-1"
    )

    Apartment::Tenant.switch(@tenant.subdomain) do
      @employee = Employee.create!(
        first_name: "Chanda", last_name: "Mwape",
        nrc: "123456/78/9", tpin: "EMP-TPIN-1",
        napsa_number: "NAPSA-001", nhima_number: "NHIMA-001",
        basic_salary: 10_000, housing_allowance: 2_000,
        hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1988, 6, 15),
        bank_name: "Stanbic Bank", bank_branch: "Lusaka",
        bank_account_number: "0123456789"
      )
      @run = PayrollRun.create!(period_year: 2026, period_month: 12)
      result = Payroll::CalculateStatutoryDeductions.call(@employee)
      Payslip.from_result!(payroll_run: @run, employee: @employee, result: result)
    end
  end

  teardown do
    if @tenant
      Apartment::Tenant.drop(@tenant.subdomain) rescue nil
      @tenant.destroy
    end
  end

  test "ZRA PAYE export includes employer TPIN, employee TPIN, chargeable income, and PAYE" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      csv = CSV.parse(Payroll::ExportZraPaye.call(@run, @tenant), headers: true)
      row = csv.first

      assert_equal @tenant.tpin, row["Employer TPIN"]
      assert_equal "2026-12", row["Period"]
      assert_equal "EMP-TPIN-1", row["Employee TPIN"]
      assert_equal "123456/78/9", row["Employee NRC"]
      assert_equal "Chanda Mwape", row["Employee Name"]
      assert_equal 12000.0, row["Gross Pay"].to_f
      assert_equal 11400.0, row["Chargeable Income"].to_f
      assert_equal 1844.0,  row["PAYE Deducted"].to_f
    end
  end

test "NAPSA iCARE export includes headers, exact column order, and DDMMYYYY DOB" do
  Apartment::Tenant.switch(@tenant.subdomain) do
    csv = CSV.parse(Payroll::ExportNapsa.call(@run, @tenant), headers: true)

    assert_equal "Account Number", csv.headers[0]
    assert_equal "Date of Birth (DDMMYYYY)", csv.headers[8]

    row = csv.first
    assert_equal @tenant.napsa_employer_no, row[0]
    assert_equal "2026", row[1]
    assert_equal "12", row[2]
    assert_equal "NAPSA-001", row[3]
    assert_equal "123456/78/9", row[4]
    assert_equal "Mwape", row[5]
    assert_equal "Chanda", row[6]
    assert_equal "15061988", row[8] # DDMMYYYY
    assert_equal 600.0, row[10].to_f # Employee NAPSA 5% of 12,000
    assert_equal 600.0, row[11].to_f # Employer NAPSA
  end
end

  test "NHIMA export calculates 1% on basic salary only" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      csv = CSV.parse(Payroll::ExportNhima.call(@run, @tenant), headers: true)
      row = csv.first

      assert_equal @tenant.nhima_employer_no, row["Employer NHIMA No"]
      assert_equal "NHIMA-001", row["Employee NHIMA No"]
      assert_equal 10000.0, row["Basic Salary"].to_f
      assert_equal 100.0, row["Employee Contribution (1%)"].to_f
      assert_equal 100.0, row["Employer Contribution (1%)"].to_f
    end
  end

  test "Bank disbursement export includes account details and net pay" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      csv = CSV.parse(Payroll::ExportBankDisbursement.call(@run, @tenant), headers: true)
      row = csv.first

      assert_equal "Chanda Mwape", row["Beneficiary Name"]
      assert_equal "Stanbic Bank", row["Bank Name"]
      assert_equal "Lusaka", row["Branch"]
      assert_equal "0123456789", row["Account Number"]
      assert_equal 9456.0, row["Amount (ZMW)"].to_f
      assert_equal "Salary 2026-12", row["Narrative"]
    end
  end
end
