require "rotp"
require "securerandom"
require "digest"

class User < ApplicationRecord
  include Apartment::Model
  pin_tenant

  belongs_to :tenant, optional: true
  has_secure_password

  ROLES = %w[system_admin payroll_manager payroll_officer hr].freeze
  MAX_FAILED_ATTEMPTS = 10
  LOCKOUT_DURATION    = 15.minutes

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, inclusion: { in: ROLES }
  validates :tenant, presence: true, unless: -> { role == "system_admin" }

  scope :active, -> { where(active: true) }

  def system_admin?      = role == "system_admin"
  def payroll_manager?   = role == "payroll_manager"
  def payroll_officer?   = role == "payroll_officer"
  def hr?                = role == "hr"

  def can_manage_users?            = payroll_manager? || system_admin?
  def can_manage_employees?        = payroll_manager? || payroll_officer? || hr?
  def can_run_payroll?             = payroll_manager? || payroll_officer?
  def can_manage_payroll_settings? = payroll_manager?
  def can_approve_payroll?         = payroll_manager?
  def can_approve_leave?           = payroll_manager? || hr?
  def can_approve_profile_changes? = payroll_manager? || hr?
  def can_configure_statutory?     = system_admin?
  def can_export_statutory?        = payroll_manager? || payroll_officer?

  RESET_EXPIRY = 2.hours

  def generate_password_reset_token!
    update_columns(
      reset_password_token: SecureRandom.urlsafe_base64(32),
      reset_password_sent_at: Time.current
    )
  end

  def clear_password_reset_token!
    update_columns(reset_password_token: nil, reset_password_sent_at: nil)
  end

  def password_reset_expired?
    reset_password_sent_at.blank? || reset_password_sent_at < RESET_EXPIRY.ago
  end

  # --- TOTP 2FA ---
  def totp_issuer
    tenant&.name.presence || "ZambiaPayroll"
  end

  def totp_provisioning_uri
    return nil if totp_secret.blank?
    ROTP::TOTP.new(totp_secret, issuer: totp_issuer).provisioning_uri(email_address)
  end

  def enable_totp!
    secret = ROTP::Base32.random
    codes  = Array.new(10) { SecureRandom.hex(4).upcase }
    update!(
      totp_secret: secret,
      totp_enabled: true,
      totp_backup_codes: codes.map { |c| Digest::SHA256.hexdigest(c) }
    )
    codes
  end

  def disable_totp!
    update!(totp_enabled: false, totp_secret: nil, totp_backup_codes: [])
  end

  def verify_totp(code, drift: 30)
    return false unless totp_enabled? && totp_secret.present?
    ROTP::TOTP.new(totp_secret, issuer: totp_issuer).verify(code.to_s.strip, drift: drift).present?
  end

  def consume_recovery_code(code)
    return false unless totp_enabled?
    digest = Digest::SHA256.hexdigest(code.to_s.strip.upcase)
    codes  = (totp_backup_codes || []).dup
    if codes.delete(digest)
      update!(totp_backup_codes: codes)
      return true
    end
    false
  end

  # --- Login lockout ---
  def locked?
    locked_until.present? && locked_until > Time.current
  end

  def record_failed_login!
    attempts = failed_login_attempts + 1
    if attempts >= MAX_FAILED_ATTEMPTS
      update_columns(failed_login_attempts: 0, locked_until: LOCKOUT_DURATION.from_now)
    else
      update_columns(failed_login_attempts: attempts)
    end
  end

  def record_successful_login!
    update_columns(failed_login_attempts: 0, locked_until: nil)
  end
end
