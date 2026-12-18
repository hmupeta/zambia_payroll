class Employee < ApplicationRecord
  # NOTE: do NOT pin_tenant here. Employees live inside each tenant's schema.

  STATUSES = %w[active terminated on_leave].freeze

  has_secure_password validations: false

  belongs_to :user, optional: true
  belongs_to :line_manager, class_name: "Employee", optional: true
  has_many :subordinates, class_name: "Employee", foreign_key: :line_manager_id

  has_many :leave_requests, dependent: :destroy
  has_many :dependants, dependent: :destroy
  has_many :profile_change_requests, dependent: :destroy
  has_many :payslips

  # --- Original Validations ---
  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :nrc, presence: true, uniqueness: true
  validates :basic_salary, presence: true, numericality: { greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validates :hire_date, presence: true

  # --- Zambian Compliance Validations ---
  validates :date_of_birth, presence: true
  validates :gender, inclusion: { in: %w[Male Female] }, allow_blank: true
  validates :nature_of_employment, inclusion: { in: %w[permanent temporary casual contract] }

  # --- Self-Service Portal Validations ---
  validates :email_address, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :email_address, uniqueness: { case_sensitive: false }, allow_blank: true
  validates :password, length: { minimum: 8 }, allow_blank: true
  validates :password, confirmation: true, allow_blank: true
  validate  :portal_requirements

  before_validation :normalize_portal_email

  # --- Scopes ---
  scope :active, -> { where(status: 'active') }
  scope :ready_for_payroll, -> {
    active.where.not(tpin: nil)
          .where.not(napsa_number: nil)
          .where.not(nhima_number: nil)
          .where.not(date_of_birth: nil)
  }

  # --- Methods ---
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

  private

  def normalize_portal_email
    self.email_address = email_address.to_s.downcase.strip.presence
  end

  def portal_requirements
    return unless portal_active?

    errors.add(:email_address, "is required when portal is enabled") if email_address.blank?
    errors.add(:password, "must be set to enable portal") if password_digest.blank?
  end
end
