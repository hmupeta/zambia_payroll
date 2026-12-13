class Employee < ApplicationRecord
  # NOTE: do NOT pin_tenant here. Employees live inside each tenant's schema.

  STATUSES = %w[active terminated on_leave].freeze

  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :nrc, presence: true, uniqueness: true
  validates :basic_salary, presence: true, numericality: { greater_than: 0 }
  validates :status, inclusion: { in: STATUSES }
  validates :hire_date, presence: true

  scope :active, -> { where(status: 'active') }
  scope :ready_for_payroll, -> { active.where.not(tpin: nil).where.not(napsa_number: nil).where.not(nhima_number: nil) }

  def full_name
    "#{first_name} #{last_name}"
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