require "test_helper"

class Payroll::WebhookProcessorTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(
      name: "Webhook Test", subdomain: "wh_test_#{SecureRandom.hex(3)}",
      tpin: "T-WH", napsa_employer_no: "N-WH", nhima_employer_no: "H-WH",
      payout_provider: "sandbox", payout_webhook_secret: "secret123"
    )

    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(
        first_name: "Web", last_name: "Hook", nrc: "WH-#{SecureRandom.hex(3)}",
        basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1),
        payment_method: "mobile_money", mobile_money_provider: "mtn", mobile_money_number: "0977123456"
      )

      @run = PayrollRun.create!(
        period_year: 2026, period_month: 12,
        status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current
      )

      @payslip = Payslip.create!(
        payroll_run: @run, employee: @emp,
        employee_name: "Web Hook", status: "calculated",
        gross_pay: 5000, basic_salary: 5000,
        napsa_insurable_earnings: 5000,
        napsa_employee: 250, napsa_employer: 250,
        chargeable_income: 4750, paye: 0,
        nhima_employee: 50, nhima_employer: 50,
        sdl_employer: 25, wc_employer: 25,
        net_pay: 4700, trace: {}
      )

      @batch = Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "mtn_momo", tenant: @tenant)
      @line = @batch.lines.first
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy
  end

  test "processes paid webhook and updates payslip + batch" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      body = {
        event_id: "evt_1",
        reference: @line.reference,
        status: "paid",
        provider_txn_id: "TXN-777"
      }.to_json
      sig = OpenSSL::HMAC.hexdigest("SHA256", "secret123", body)

      res = Payroll::WebhookProcessor.call(
        tenant: @tenant, provider: "mtn_momo", raw_body: body, signature: sig
      )

      assert res.processed
      assert_equal "paid", @line.reload.status
      assert_equal "paid", @payslip.reload.status
      assert_equal "paid", @batch.reload.status
      assert_equal "TXN-777", @line.provider_txn_id
    end
  end

  test "rejects invalid signature" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      body = { event_id: "evt_2", reference: @line.reference, status: "paid" }.to_json
      assert_raises(ArgumentError) do
        Payroll::WebhookProcessor.call(
          tenant: @tenant, provider: "mtn_momo", raw_body: body, signature: "bogus"
        )
      end
    end
  end

  test "is idempotent on duplicate event_id" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      body = { event_id: "evt_3", reference: @line.reference, status: "paid" }.to_json
      Payroll::WebhookProcessor.call(tenant: @tenant, provider: "mtn_momo", raw_body: body, signature: nil, skip_signature: true)
      res = Payroll::WebhookProcessor.call(tenant: @tenant, provider: "mtn_momo", raw_body: body, signature: nil, skip_signature: true)

      refute res.processed
      assert_match(/duplicate/, res.ignored)
    end
  end
end
