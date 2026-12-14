class Employee < ApplicationRecord
  # NOTE: do NOT pin_tenant here. Employees live inside each tenant's schema.

  STATUSES = %w[active terminated on_leave].freeze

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

  # --- Scopes ---
  scope :active, -> { where(status: 'active') }
  
  # Updated to ensure DOB is present before attempting to generate statutory returns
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

  # Helper for NAPSA iCARE Export (DDMMYYYY)
  def formatted_dob
    date_of_birth&.strftime("%d%m%Y")
  end

  # Sum of all pay components. Consumed by Payroll::CalculateStatutoryDeductions.
  def gross_pay
    basic_salary + housing_allowance + transport_allowance + other_allowances + overtime + bonus
  end

  # Override point for the NAPSA base calculation. Defaults to gross pay,
  # which matches the current interpretation. If a Zambian tax practitioner
  # later confirms NAPSA is calculated on basic salary, override this method
  # — no service changes needed.
  def napsa_insurable_earnings
    gross_pay
  end

  def disabled?
    disabled
  end
end