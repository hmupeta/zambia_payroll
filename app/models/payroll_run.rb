class PayrollRun < ApplicationRecord
  # Tenant-scoped. Do NOT pin to public.

  STATUSES = %w[draft processing pending_approval rejected completed failed locked].freeze

  has_many :payslips, dependent: :destroy

  validates :period_year,  presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 2000 }
  validates :period_month, presence: true, numericality: { only_integer: true, in: 1..12 }
  validates :status, inclusion: { in: STATUSES }
  validates :period_month, uniqueness: { scope: :period_year, message: "already has a payroll run for this year" }

  scope :for_period, ->(year, month) { where(period_year: year, period_month: month) }
  scope :locked,     -> { where.not(locked_at: nil) }

  def locked?
    locked_at.present?
  end

  def editable?
    %w[draft rejected failed].include?(status) && !locked?
  end

  def pending_approval?
    status == "pending_approval"
  end

  # Maker submits the calculated run for Manager approval
  def submit_for_approval!(user)
    update!(
      status: "pending_approval",
      submitted_by_id: user.id,
      submitted_at: Time.current,
      rejected_by_id: nil,
      rejected_at: nil,
      rejection_reason: nil
    )
  end

  # Checker (Payroll Manager) approves; enforces four-eyes principle
  def approve!(user)
    if user.id == submitted_by_id
      raise ArgumentError, "Maker-checker violation: the same user cannot approve a payroll run they submitted."
    end

    update!(
      status: "approved",
      approved_by_id: user.id,
      approved_at: Time.current,
      locked_at: Time.current,
      processed_at: processed_at || Time.current
    )
  end

  # Checker rejects and sends back to draft/rejected state
  def reject!(user, reason)
    update!(
      status: "rejected",
      rejected_by_id: user.id,
      rejected_at: Time.current,
      rejection_reason: reason
    )
  end

  # Backward-compatible lock for admin override if needed
  def lock!
    update!(status: "locked", locked_at: Time.current)
  end

  def recompute_totals!
    sums = payslips.pluck(
      Arel.sql("COALESCE(SUM(gross_pay), 0)"),
      Arel.sql("COALESCE(SUM(napsa_employee), 0)"),
      Arel.sql("COALESCE(SUM(napsa_employer), 0)"),
      Arel.sql("COALESCE(SUM(paye), 0)"),
      Arel.sql("COALESCE(SUM(nhima_employee), 0)"),
      Arel.sql("COALESCE(SUM(nhima_employer), 0)"),
      Arel.sql("COALESCE(SUM(sdl_employer), 0)"),
      Arel.sql("COALESCE(SUM(net_pay), 0)")
    ).first

    update!(
      total_gross:          sums[0],
      total_napsa_employee: sums[1],
      total_napsa_employer: sums[2],
      total_paye:           sums[3],
      total_nhima_employee: sums[4],
      total_nhima_employer: sums[5],
      total_sdl_employer:   sums[6],
      total_net:            sums[7]
    )
  end
end
