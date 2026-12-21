class Employee < ApplicationRecord
  STATUSES = %w[active terminated on_leave].freeze

  has_secure_password validations: false

  belongs_to :user, optional: true
  belongs_to :line_manager, class_name: "Employee", optional: true
  has_many :subordinates, class_name: "Employee", foreign_key: :line_manager_id

  has_many :leave_requests, dependent: :destroy
  has_many :dependants, dependent: :destroy
  has_many :profile_change_requests, dependent: :destroy
  has_many :payslips
  has_one :onboarding_checklist, dependent: :destroy
  has_many :training_records, dependent: :destroy
  has_many :disciplinary_cases, dependent: :destroy
  has_many :attendance_entries, dependent: :destroy

  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :nrc, presence: true, uniqueness: true
  validates :basic_salary, presence: true, numericality: { greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validates :hire_date, presence: true

  validates :date_of_birth, presence: true
  validates :gender, inclusion: { in: %w[Male Female] }, allow_blank: true
  validates :nature_of_employment, inclusion: { in: %w[permanent temporary casual contract] }

  validates :email_address, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :email_address, uniqueness: { case_sensitive: false }, allow_blank: true
  validates :password, length: { minimum: 8 }, allow_blank: true
  validates :password, confirmation: true, allow_blank: true
  validate  :portal_requirements

  before_validation :normalize_portal_email

  after_create :ensure_onboarding_checklist

  scope :active, -> { where(status: 'active') }
  scope :ready_for_payroll, -> {
    active.where.not(tpin: nil)
          .where.not(napsa_number: nil)
          .where.not(nhima_number: nil)
          .where.not(date_of_birth: nil)
  }

  def full_name
    "#{first_name} #{last_name}"
  end

  def formatted_dob
    date_of_birth&.strftime("%d%m%Y")
  end

  def gross_pay
    basic_salary + housing_allowance + transport_allowance + other_allowances + overtime + bonus
  end

  def napsa_insurable_earnings
    gross_pay
  end

  def disabled?
    disabled
  end

  def portal_ready?
    portal_active? && email_address.present? && password_digest.present?
  end

  def line_manager?
    subordinates.exists?
  end

  # Used by Payroll::GroupPayslipsByBank and DisbursementBatchBuilder to split
  # payslips into bank files or mobile-money payout batches.
  def payout_bank_key
    if payment_method == "mobile_money" && mobile_money_provider.present?
      case mobile_money_provider.to_s.downcase
      when /mtn/ then "mtn_momo"
      when /airtel/ then "airtel_money"
      when /zamtel/ then "zamtel_money"
      else "#{mobile_money_provider.to_s.downcase}_money"
      end
    else
      Payroll::GroupPayslipsByBank.normalize_bank(bank_name)
    end
  end

  private


  def ensure_onboarding_checklist
    OnboardingChecklist.find_or_create_by!(employee_id: id) do |c|
      c.hire_date          = hire_date
      c.probation_end_date = hire_date + 90.days
      c.status             = "in_progress"
    end
  rescue StandardError => e
    Rails.logger.warn("[Employee] onboarding checklist creation failed: #{e.class}: #{e.message}")
  end

  def normalize_portal_email
    self.email_address = email_address.to_s.downcase.strip.presence
  end

  def portal_requirements
    return unless portal_active?

    errors.add(:email_address, "is required when portal is enabled") if email_address.blank?
    errors.add(:password, "must be set to enable portal") if password_digest.blank?
  end
end
