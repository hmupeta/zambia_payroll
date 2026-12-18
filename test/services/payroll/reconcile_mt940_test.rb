require "test_helper"

class Payroll::ReconcileMt940Test < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "Rec MT", subdomain: "rmt_#{SecureRandom.hex(3)}",
                              tpin: "T-RM", napsa_employer_no: "N", nhima_employer_no: "H")

    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp1 = Employee.create!(first_name: "A", last_name: "One", nrc: "RM-A-#{SecureRandom.hex(3)}",
                                basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
                                date_of_birth: Date.new(1990, 1, 1), bank_name: "FNB", bank_account_number: "1111111111")
      @emp2 = Employee.create!(first_name: "B", last_name: "Two", nrc: "RM-B-#{SecureRandom.hex(3)}",
                                basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
                                date_of_birth: Date.new(1990, 1, 1), bank_name: "FNB", bank_account_number: "2222222222")
      @run = PayrollRun.create!(period_year: 2026, period_month: 12, status: "approved",
                                 approved_by_id: 1, approved_at: Time.current, locked_at: Time.current)
      @ps1 = Payslip.create!(payroll_run: @run, employee: @emp1, employee_name: "A One", status: "calculated",
                              gross_pay: 5000, basic_salary: 5000, napsa_insurable_earnings: 5000,
                              napsa_employee: 250, napsa_employer: 250, chargeable_income: 4750, paye: 0,
                              nhima_employee: 50, nhima_employer: 50, sdl_employer: 25, wc_employer: 25,
                              net_pay: 4700, trace: {})
      @ps2 = Payslip.create!(payroll_run: @run, employee: @emp2, employee_name: "B Two", status: "calculated",
                              gross_pay: 5000, basic_salary: 5000, napsa_insurable_earnings: 5000,
                              napsa_employee: 250, napsa_employer: 250, chargeable_income: 4750, paye: 0,
                              nhima_employee: 50, nhima_employer: 50, sdl_employer: 25, wc_employer: 25,
                              net_pay: 4700, trace: {})
      @batch = Payroll::DisbursementBatchBuilder.call(payroll_run: @run, bank_key: "fnb", tenant: @tenant)
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "reconciles MT940 — debit marks paid, credit marks returned" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      content = <<~MT
        :20:STMT
        :25:12345
        :60F:C261231ZMW10000,00
        :61:261231D4700,00NTRFNONREF//TXN001
        PAY-#{@run.id}-#{@ps1.id}
        :61:261231C4700,00NTRFNONREF//TXN002
        PAY-#{@run.id}-#{@ps2.id}
        :86:RETURNED
        :62F:C261231ZMW10000,00
        -
      MT

      res = Payroll::ReconcileBankStatement.call(batch: @batch, io: StringIO.new(content))

      assert_equal :mt940, res.format
      assert_equal 2, res.matched
      assert_equal "paid", @ps1.reload.status
      assert_equal "failed", @ps2.reload.status
      line1 = @batch.lines.find_by(payslip_id: @ps1.id)
      line2 = @batch.lines.find_by(payslip_id: @ps2.id)
      assert_equal "paid", line1.status
      assert_equal "returned", line2.status
      assert_equal "partially_paid", @batch.reload.status
    end
  end
end
