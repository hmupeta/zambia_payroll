class Payslip < ApplicationRecord
  STATUSES = %w[calculated paid failed].freeze

  belongs_to :payroll_run
  belongs_to :employee

  validates :employee_name, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :employee_id, uniqueness: { scope: :payroll_run_id }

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

  # Only block updates once the payslip is persisted AND its parent run
  # is approved/locked. New payslips can still be created (e.g. seed, tests,
  # direct admin creation) even if the run is locked.
  def readonly?
    return false unless persisted?

    super || payroll_run&.locked? || payroll_run&.status.in?(%w[approved locked]) || false
  end
end
