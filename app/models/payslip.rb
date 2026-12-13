class Payslip < ApplicationRecord
  # Tenant-scoped. Do NOT pin to public.

  STATUSES = %w[calculated paid failed].freeze

  belongs_to :payroll_run
  belongs_to :employee

  validates :employee_name, presence: true
  validates :status,        inclusion: { in: STATUSES }
  validates :employee_id,   uniqueness: { scope: :payroll_run_id }

  # Build a Payslip from a Payroll::CalculateStatutoryDeductions::Result.
  # Everything from the Result is frozen onto the row.
  def self.from_result!(payroll_run:, employee:, result:)
    create!(
      payroll_run: payroll_run,
      employee: employee,
      employee_name: employee.full_name,
      status: 'calculated',
      gross_pay: result.gross_pay,
      basic_salary: result.basic_salary,
      napsa_insurable_earnings: result.napsa_insurable_earnings,
      napsa_employee: result.napsa_employee,
      napsa_employer: result.napsa_employer,
      chargeable_income: result.chargeable_income,
      paye: result.paye,
      nhima_employee: result.nhima_employee,
      nhima_employer: result.nhima_employer,
      sdl_employer: result.sdl_employer,
      net_pay: result.net_pay,
      trace: result.trace
    )
  end

  # Refuse edits to payslips whose parent run is locked. Payslips are an
  # audit record; corrections happen via a correction run, not by editing.
  def readonly?
    super || payroll_run&.locked? || false
  end
end