class Interview < ApplicationRecord
  # Tenant-scoped.

  MODES = %w[in_person phone video].freeze
  OUTCOMES = %w[pending passed failed no_show].freeze

  belongs_to :candidate

  validates :scheduled_at, presence: true
  validates :mode, inclusion: { in: MODES }
  validates :outcome, inclusion: { in: OUTCOMES }
  validates :duration_minutes, numericality: { only_integer: true, greater_than: 0 }

  scope :upcoming, -> { where("scheduled_at >= ?", Time.current).where(outcome: "pending").order(:scheduled_at) }
  scope :pending, -> { where(outcome: "pending") }

  def mark_passed!    = update!(outcome: "passed",    conducted_at: Time.current)
  def mark_failed!    = update!(outcome: "failed",    conducted_at: Time.current)
  def mark_no_show!   = update!(outcome: "no_show",   conducted_at: Time.current)
end
