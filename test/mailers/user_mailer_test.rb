# test/mailers/user_mailer_test.rb
require "test_helper"

class UserMailerTest < ActionMailer::TestCase
  test "password_reset" do
    tenant = Tenant.find_by(subdomain: "acme") || Tenant.create!(name: "Acme", subdomain: "acme_test", tpin: "1", napsa_employer_no: "1", nhima_employer_no: "1")
    user = tenant.users.create!(name: "Test", email_address: "test@example.com", password: "password123", role: "payroll_manager")
    user.generate_password_reset_token!

    email = UserMailer.password_reset(user, tenant)

    assert_emails 1 do
      email.deliver_now
    end
    assert_equal ["test@example.com"], email.to
    assert_match "Reset your", email.subject
    assert_match "password_reset", email.body.encoded
  end
end