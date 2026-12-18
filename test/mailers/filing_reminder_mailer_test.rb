require "test_helper"

class FilingReminderMailerTest < ActionMailer::TestCase
  self.use_transactional_tests = false

  test "reminder email lists overdue filings" do
    tenant = Tenant.create!(name: "Rem Test", subdomain: "rem_#{SecureRandom.hex(3)}",
                            tpin: "T-REM", napsa_employer_no: "N-REM", nhima_employer_no: "H-REM")
    user = tenant.users.create!(name: "Manager", email_address: "mgr@rem.zm", password: "password123", role: "payroll_manager")

    filing = Apartment::Tenant.switch(tenant.subdomain) do
      StatutoryFiling.create!(
        filing_type: "paye", period_year: 2026, period_month: 10,
        due_date: Date.current - 5.days, status: "pending"
      )
    end

    email = FilingReminderMailer.reminder(user, tenant, [filing])

    assert_equal ["mgr@rem.zm"], email.to
    assert_match(/statutory filing/i, email.subject)
    assert_match(/PAYE/, email.body.encoded)
  ensure
    Apartment::Tenant.drop(tenant.subdomain) rescue nil
    tenant.destroy rescue nil
  end
end
