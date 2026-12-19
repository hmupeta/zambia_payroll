class AttendanceEntry < ApplicationRecord
  # Tenant-scoped.

  STATUSES = %w[clocked_in complete missing_out].freeze

  belongs_to :employee

  validates :work_date, presence: true
  validates :clock_in_at, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :employee_id, uniqueness: { scope: :work_date, message: "already has an attendance entry for that date" }

  scope :for_period, ->(year, month) {
    start_date = Date.new(year, month, 1)
    where(work_date: start_date..start_date.end_of_month)
  }
  scope :open_entries, -> { where(status: "clocked_in") }
  scope :with_overtime, -> { where("overtime_hours > 0") }

  def duration_hours
    return 0.0 if clock_in_at.blank? || clock_out_at.blank?

    ((clock_out_at - clock_in_at) / 3600.0).round(2)
  end
end
