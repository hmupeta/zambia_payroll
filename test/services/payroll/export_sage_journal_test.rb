require "test_helper"

class Payroll::ExportSageJournalTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "Sage Test", subdomain: "sage_test_#{SecureRandom.hex(3)}",
                              tpin: "T-S", napsa_employer_no: "N-S", nhima_employer_no: "H-S")

    Apartment::Tenant.switch(@tenant.subdomain) do
      @run = PayrollRun.create!(
        period_year: 2026, period_month: 12,
        status: "approved", approved_by_id: 1, approved_at: Time.current, locked_at: Time.current,
        payment_date: Date.new(2026, 12, 28)
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy
  end

  test "journal balances debits == credits" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      csv = Payroll::ExportSageJournal.call(@run, @tenant)
      rows = CSV.parse(csv, headers: true)
      debits = rows.sum { |r| r["Debit"].to_f }
      credits = rows.sum { |r| r["Credit"].to_f }

      assert_in_delta debits, credits, 0.01
    end
  end
end
