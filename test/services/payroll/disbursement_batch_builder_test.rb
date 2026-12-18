require "test_helper"

class Payroll::DisbursementBatchBuilderTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "Batch Test", subdomain: "batch_test_#{SecureRandom.hex(3)}",
                              tpin: "T-BT", napsa_employer_no: "N-BT", nhima_employer_no: "H-BT")

    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(
        first_name: "Test", last_name: "Batch", nrc: "BATCH-#{SecureRandom.hex(3)}",
        basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1),
        bank_name: "FNB", bank_account_number: "0123456789"
      )

      @run = PayrollRun.create!(
        period_year: 2026, period_month: 12,
        status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current
      )

      @payslip = Payslip.create!(
        payroll_run: @run, employee: @emp,
        employee_name: "Test Batch", status: "calculated",
        gross_pay: 5000, basic_salary: 5000,
        napsa_insurable_earnings: 5000,
        napsa_employee: 250, napsa_employer: 250,
        chargeable_income: 4750, paye: 0,
        nhima_employee: 50, nhima_employer: 50,
        sdl_employer: 25, wc_employer: 25,
        net_pay: 4700, trace: {}
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy
  end

  test "creates a batch with lines for an approved run" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      batch = Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "fnb", tenant: @tenant)

      assert_equal "fnb", batch.bank_key
      assert_equal "generated", batch.status
      assert_equal 1, batch.lines.count
      assert_equal @payslip.id, batch.lines.first.payslip_id
      assert_equal BigDecimal("4700.0"), batch.total_amount.to_d
      assert_equal "PAY-#{@run.id}-#{@payslip.id}", batch.lines.first.reference
    end
  end

  test "rejects unapproved run" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      @run.update_columns(status: "pending_approval", locked_at: nil)
      assert_raises(ArgumentError) do
        Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "fnb", tenant: @tenant)
      end
    end
  end

  test "is idempotent while generated" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      b1 = Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "fnb", tenant: @tenant)
      b2 = Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "fnb", tenant: @tenant)

      assert_equal b1.id, b2.id
      assert_equal 1, b2.lines.reload.count
    end
  end
end
