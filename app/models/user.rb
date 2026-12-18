class User < ApplicationRecord
  include Apartment::Model
  pin_tenant

  belongs_to :tenant, optional: true
  has_secure_password

  ROLES = %w[system_admin payroll_manager payroll_officer hr].freeze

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

  def can_manage_users?           = payroll_manager? || system_admin?
  def can_manage_employees?       = payroll_manager? || payroll_officer? || hr?
  def can_run_payroll?            = payroll_manager? || payroll_officer?
  def can_manage_payroll_settings? = payroll_manager?
  def can_approve_payroll?        = payroll_manager?
  def can_approve_leave?          = payroll_manager? || hr?
  def can_approve_profile_changes? = payroll_manager? || hr?
  def can_configure_statutory?    = system_admin?
  def can_export_statutory?       = payroll_manager? || payroll_officer?

  RESET_EXPIRY = 2.hours

  def generate_password_reset_token!
    update_columns(reset_password_token: SecureRandom.urlsafe_base64(32), reset_password_sent_at: Time.current)
  end

  def clear_password_reset_token!
    update_columns(reset_password_token: nil, reset_password_sent_at: nil)
  end

  def password_reset_expired?
    reset_password_sent_at.blank? || reset_password_sent_at < RESET_EXPIRY.ago
  end
end
