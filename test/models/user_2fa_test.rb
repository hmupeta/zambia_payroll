require "test_helper"
require "rotp"

class User2faTest < ActiveSupport::TestCase
  def make_user(suffix = SecureRandom.hex(3))
    tenant = Tenant.create!(name: "TFA Test #{suffix}", subdomain: "tfa_#{suffix}",
                            tpin: "T-TFA", napsa_employer_no: "N", nhima_employer_no: "H")
    tenant.users.create!(name: "TFA User", email_address: "tfa_#{suffix}@example.zm",
                         password: "password123", role: "payroll_manager")
  end

  test "enable_totp! generates secret + 10 hashed recovery codes" do
    user = make_user
    codes = user.enable_totp!
    user.reload
    assert user.totp_enabled?
    assert user.totp_secret.present?
    assert_equal 10, codes.size
    assert_equal 10, user.totp_backup_codes.size
    codes.each { |c| assert_not_includes user.totp_backup_codes, c }
  end

  test "verify_totp accepts valid code from the secret" do
    user = make_user
    user.enable_totp!
    code = ROTP::TOTP.new(user.totp_secret, issuer: user.totp_issuer).now
    assert user.verify_totp(code)
    refute user.verify_totp("000000")
  end

  test "consume_recovery_code consumes each code once" do
    user = make_user
    codes = user.enable_totp!
    assert user.consume_recovery_code(codes.first)
    refute user.consume_recovery_code(codes.first)
    assert_equal 9, user.reload.totp_backup_codes.size
  end

  test "login lockout after 10 failed attempts" do
    user = make_user
    10.times { user.record_failed_login! }
    assert user.locked?
    assert_equal 0, user.failed_login_attempts
    assert user.locked_until > Time.current
  end

  test "successful login clears lockout" do
    user = make_user
    10.times { user.record_failed_login! }
    user.record_successful_login!
    refute user.locked?
    assert_equal 0, user.failed_login_attempts
  end
end
