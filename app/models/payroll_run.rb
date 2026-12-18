class PayrollRun < ApplicationRecord
  # Tenant-scoped. Do NOT pin_tenant here.

  STATUSES = %w[draft processing pending_approval approved rejected completed failed locked].freeze

  has_many :payslips, dependent: :destroy
  has_many :disbursement_batches, dependent: :destroy

  after_update :ensure_statutory_filings, if: -> { saved_change_to_status? && approved_or_locked? }

  validates :period_year,  presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 2000 }
  validates :period_month, presence: true, numericality: { only_integer: true, in: 1..12 }
  validates :status, inclusion: { in: STATUSES }
  validates :period_month, uniqueness: { scope: :period_year, message: "already has a payroll run for this year" }

  scope :for_period, ->(year, month) { where(period_year: year, period_month: month) }
  scope :locked,     -> { where.not(locked_at: nil) }

  def locked?
    locked_at.present?
  end

  # Exports (ZRA, NAPSA, NHIMA, Bank, Payslip PDF) are unlocked only after approval/lock.
  def approved_or_locked?
    %w[approved locked].include?(status) || locked_at.present?
  end
  alias_method :exportable?, :approved_or_locked?

  def awaiting_approval?
    status == "pending_approval"
  end

  def pending_approval?
    status == "pending_approval"
  end

  def submittable?
    !locked? && !approved_or_locked? && %w[draft completed rejected].include?(status) && payslips.any?
  end

  def editable?
    %w[draft rejected failed].include?(status) && !locked?
  end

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

  def approve!(user)
    if submitted_by_id.present? && user.id == submitted_by_id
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

  def reject!(user, reason)
    if submitted_by_id.present? && user.id == submitted_by_id
      raise ArgumentError, "Maker-checker violation: the same user cannot reject a payroll run they submitted."
    end

    update!(
      status: "rejected",
      rejected_by_id: user.id,
      rejected_at: Time.current,
      rejection_reason: reason
    )
  end

  def lock!
    update!(status: "locked", locked_at: Time.current)
  end

  # Bulk SQL update bypasses Payslip#readonly? for approved/locked runs.
  def recompute_wcfcb!(tenant)
    rate = tenant&.wcfcb_rate.to_d
    return if rate <= 0

    payslips.update_all(["wc_employer = ROUND(gross_pay * ?, 2)", rate])
    update_column(:total_wc_employer, payslips.sum(:wc_employer))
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
      Arel.sql("COALESCE(SUM(net_pay), 0)"),
      Arel.sql("COALESCE(SUM(wc_employer), 0)")
    ).first

    update!(
      total_gross:          sums[0],
      total_napsa_employee: sums[1],
      total_napsa_employer: sums[2],
      total_paye:           sums[3],
      total_nhima_employee: sums[4],
      total_nhima_employer: sums[5],
      total_sdl_employer:   sums[6],
      total_net:            sums[7],
      total_wc_employer:    sums[8]
    )
  end

  private

  def ensure_statutory_filings
    StatutoryFiling.ensure_for_run!(self)
  rescue StandardError => e
    Rails.logger.error "[PayrollRun] filing ensure failed: #{e.class}: #{e.message}"
  end
end
