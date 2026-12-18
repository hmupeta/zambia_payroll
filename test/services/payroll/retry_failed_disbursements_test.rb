require "test_helper"

class Payroll::RetryFailedDisbursementsTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "Retry Test", subdomain: "rt_test_#{SecureRandom.hex(3)}",
                              tpin: "T-RT", napsa_employer_no: "N-RT", nhima_employer_no: "H-RT")

    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(
        first_name: "Retry", last_name: "Emp", nrc: "RT-#{SecureRandom.hex(3)}",
        basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1),
        bank_name: "FNB", bank_account_number: "0123456789"
      )

      @run = PayrollRun.create!(
        period_year: 2026, period_month: 10,
        status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current
      )

      @payslip = Payslip.create!(
        payroll_run: @run, employee: @emp,
        employee_name: "Retry Emp", status: "calculated",
        gross_pay: 5000, basic_salary: 5000,
        napsa_insurable_earnings: 5000,
        napsa_employee: 250, napsa_employer: 250,
        chargeable_income: 4750, paye: 0,
        nhima_employee: 50, nhima_employer: 50,
        sdl_employer: 25, wc_employer: 25,
        net_pay: 4700, trace: {}
      )

      @batch = Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "fnb", tenant: @tenant)
      @batch.lines.first.update!(status: "failed", failure_reason: "Account closed")
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy
  end

  test "creates retry batch with bumped attempt reference" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      retry_batch = Payroll::RetryFailedDisbursements.call(batch: @batch, tenant: @tenant)

      assert_equal @batch.id, retry_batch.parent_batch_id
      assert_equal 1, retry_batch.lines.count
      new_line = retry_batch.lines.first
      assert_equal 2, new_line.attempt
      assert_match(/-R2\z/, new_line.reference)
      assert_equal "pending", new_line.status
    end
  end
end
