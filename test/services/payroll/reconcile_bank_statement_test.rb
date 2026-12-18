require "test_helper"
require "stringio"

class Payroll::ReconcileBankStatementTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "Recon Test", subdomain: "recon_test_#{SecureRandom.hex(3)}",
                              tpin: "T-R", napsa_employer_no: "N-R", nhima_employer_no: "H-R")

    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(
        first_name: "Recon", last_name: "Emp", nrc: "RECON-#{SecureRandom.hex(3)}",
        basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1),
        bank_name: "FNB", bank_account_number: "1111111111"
      )

      @run = PayrollRun.create!(
        period_year: 2026, period_month: 11,
        status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current
      )

      @payslip = Payslip.create!(
        payroll_run: @run, employee: @emp,
        employee_name: "Recon Emp", status: "calculated",
        gross_pay: 5000, basic_salary: 5000,
        napsa_insurable_earnings: 5000,
        napsa_employee: 250, napsa_employer: 250,
        chargeable_income: 4750, paye: 0,
        nhima_employee: 50, nhima_employer: 50,
        sdl_employer: 25, wc_employer: 25,
        net_pay: 4700, trace: {}
      )

      @batch = Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "fnb", tenant: @tenant)
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy
  end

  test "marks paid line, flips payslip, updates batch" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      csv = "reference,status,bank_txn_ref,failure_reason\n" \
            "PAY-#{@run.id}-#{@payslip.id},paid,TXN999,\n"
      io = StringIO.new(csv)

      res = Payroll::ReconcileBankStatement.call(batch: @batch, io: io)

      assert_equal 1, res.matched
      assert_equal 0, res.unmatched.size
      @batch.reload
      assert_equal "paid", @batch.status
      assert_equal "paid", @payslip.reload.status
      line = @batch.lines.first
      assert_equal "paid", line.status
      assert_equal "TXN999", line.bank_txn_ref
    end
  end

  test "marks failed line with reason" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      csv = "reference,status,bank_txn_ref,failure_reason\n" \
            "PAY-#{@run.id}-#{@payslip.id},failed,TXN888,Account closed\n"
      res = Payroll::ReconcileBankStatement.call(batch: @batch, io: StringIO.new(csv))

      assert_equal 1, res.matched
      @batch.reload
      assert_equal "failed", @batch.status
      assert_equal "failed", @payslip.reload.status
      assert_equal "Account closed", @batch.lines.first.failure_reason
    end
  end

  test "reports unmatched reference" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      csv = "reference,status\nPAY-999-999,paid\n"
      res = Payroll::ReconcileBankStatement.call(batch: @batch, io: StringIO.new(csv))

      assert_equal 0, res.matched
      assert_equal 1, res.unmatched.size
    end
  end
end
