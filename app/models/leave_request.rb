class LeaveRequest < ApplicationRecord
  LEAVE_TYPES    = %w[annual sick maternity compassionate unpaid].freeze
  STATUSES       = %w[pending approved rejected cancelled].freeze
  MANAGER_STATES = %w[pending endorsed rejected not_required].freeze

  belongs_to :employee
  belongs_to :decided_by, class_name: "User", optional: true
  belongs_to :manager_decided_by, class_name: "Employee", optional: true

  validates :leave_type, inclusion: { in: LEAVE_TYPES }
  validates :status,     inclusion: { in: STATUSES }
  validates :start_date, presence: true
  validates :end_date,   presence: true
  validates :days, numericality: { only_integer: true, greater_than: 0 }
  validates :manager_status, inclusion: { in: MANAGER_STATES }

  before_validation :assign_manager_fields
  before_validation :compute_days
  validate :end_after_start
  validate :no_overlap, on: :create

  scope :pending,  -> { where(status: "pending") }
  scope :approved, -> { where(status: "approved") }

  private

  def assign_manager_fields
    self.line_manager_id ||= employee&.line_manager_id
    self.manager_status = "not_required" if line_manager_id.blank? && manager_status.blank?
    self.manager_status ||= "pending"
  end

  def compute_days
    return if start_date.blank? || end_date.blank?
    if end_date < start_date
      self.days = 0
      return
    end

    # Weekdays only (Mon–Fri)
    weekday_dates = (start_date..end_date).select { |d| (1..5).include?(d.wday) }

    # Optionally exclude public holidays (Zambia, shared table)
    begin
      if PayrollSetting.current.skip_public_holidays_for_leave?
        holidays = PublicHoliday.for_country("ZM").between(start_date, end_date).pluck(:holiday_date)
        weekday_dates -= holidays
      end
    rescue ActiveRecord::StatementInvalid, NoMethodError
      # If payroll_settings or public_holidays table not ready (rare edge case), fall back to weekday count.
    end

    self.days = weekday_dates.size
  end

  def end_after_start
    return if start_date.blank? || end_date.blank?
    errors.add(:end_date, "must be on or after start date") if end_date < start_date
  end

  def no_overlap
    return if employee_id.blank? || start_date.blank? || end_date.blank?
    return if %w[cancelled rejected].include?(status)

    scope = employee.leave_requests.where(status: %w[pending approved])
    scope = scope.where.not(id: id) if persisted?

    if scope.where("start_date <= ? AND end_date >= ?", end_date, start_date).exists?
      errors.add(:base, "Overlaps with an existing leave request")
    end
  end
end
