class StatutoryFiling < ApplicationRecord
  FILING_TYPES = %w[paye napsa nhima sdl wcfcb].freeze
  STATUSES     = %w[pending generated submitted late].freeze

  belongs_to :payroll_run, optional: true

  validates :filing_type, inclusion: { in: FILING_TYPES }
  validates :status,      inclusion: { in: STATUSES }
  validates :period_year, presence: true
  validates :due_date,    presence: true

  scope :pending,  -> { where(status: %w[pending generated]) }
  scope :overdue,  -> { where(status: %w[pending generated late]).where("due_date < ?", Date.current) }
  scope :for_period, ->(y, m) { where(period_year: y, period_month: m) }

  # Create monthly filings (paye, napsa, nhima, sdl) for an approved/locked run.
  def self.ensure_for_run!(run)
    due = monthly_due_date(run.period_year, run.period_month)
    %w[paye napsa nhima sdl].each do |ft|
      find_or_create_by!(payroll_run_id: run.id, filing_type: ft) do |f|
        f.period_year  = run.period_year
        f.period_month = run.period_month
        f.due_date     = due
        f.status       = "pending"
      end
    end
  end

  # WCFCB annual return for a calendar year.
  def self.ensure_wcfcb_annual!(year)
    due = Date.new(year + 1, 1, 31)
    find_or_create_by!(filing_type: "wcfcb", period_year: year) do |f|
      f.period_month = nil
      f.due_date     = due
      f.status       = "pending"
    end
  end

  def self.monthly_due_date(year, month)
    (Date.new(year, month, 1) + 1.month).change(day: 10)
  end

  def overdue?
    status != "submitted" && due_date.present? && due_date < Date.current
  end

  def badge_class
    if status == "submitted"
      "bg-green-100 text-green-800 border-green-300"
    elsif overdue?
      "bg-red-100 text-red-700 border-red-300"
    else
      "bg-amber-100 text-amber-800 border-amber-300"
    end
  end

  def label
    if filing_type == "wcfcb"
      "WCFCB Annual #{period_year}"
    else
      "#{filing_type.upcase} #{period_year}/#{period_month.to_s.rjust(2, '0')}"
    end
  end
end
