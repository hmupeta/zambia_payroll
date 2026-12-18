require "test_helper"

class Payroll::DisbursementBatchSubmitterTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(
      name: "Submit Test", subdomain: "sub_test_#{SecureRandom.hex(3)}",
      tpin: "T-SUB", napsa_employer_no: "N-SUB", nhima_employer_no: "H-SUB",
      payout_provider: "sandbox", mobile_money_enabled: true
    )

    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(
        first_name: "Sub", last_name: "Emp", nrc: "SUB-#{SecureRandom.hex(3)}",
        basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1),
        payment_method: "mobile_money", mobile_money_provider: "mtn", mobile_money_number: "0977000000"
      )

      @run = PayrollRun.create!(
        period_year: 2026, period_month: 9,
        status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current
      )

      @payslip = Payslip.create!(
        payroll_run: @run, employee: @emp,
        employee_name: "Sub Emp", status: "calculated",
        gross_pay: 5000, basic_salary: 5000,
        napsa_insurable_earnings: 5000,
        napsa_employee: 250, napsa_employer: 250,
        chargeable_income: 4750, paye: 0,
        nhima_employee: 50, nhima_employer: 50,
        sdl_employer: 25, wc_employer: 25,
        net_pay: 4700, trace: {}
      )

      @batch = Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "mtn_momo", tenant: @tenant)
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy
  end

  test "sandbox gateway submits lines and marks batch submitted" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      res = Payroll::DisbursementBatchSubmitter.call(batch: @batch, tenant: @tenant)

      assert_equal 1, res[:submitted]
      assert_equal 0, res[:failed]
      assert_equal "submitted", @batch.reload.status
      line = @batch.lines.first
      assert_equal "submitted", line.status
      assert_match(/\ASBX-/, line.provider_txn_id)
    end
  end
end
