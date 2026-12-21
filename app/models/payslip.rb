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
      overtime: result.respond_to?(:overtime_used) ? result.overtime_used : employee.overtime,
      housing_allowance: employee.respond_to?(:housing_allowance) ? employee.housing_allowance : 0,
      transport_allowance: employee.respond_to?(:transport_allowance) ? employee.transport_allowance : 0,
      other_allowances: employee.respond_to?(:other_allowances) ? employee.other_allowances : 0,
      bonus: employee.respond_to?(:bonus) ? employee.bonus : 0,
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

  def readonly?
    return false unless persisted?

    super || payroll_run&.locked? || payroll_run&.status.in?(%w[approved locked]) || false
  end
end
