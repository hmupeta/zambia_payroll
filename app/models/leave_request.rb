class LeaveRequest < ApplicationRecord
  LEAVE_TYPES = %w[annual sick maternity compassionate unpaid].freeze
  STATUSES    = %w[pending approved rejected cancelled].freeze

  belongs_to :employee
  belongs_to :decided_by, class_name: "User", optional: true

  validates :leave_type, inclusion: { in: LEAVE_TYPES }
  validates :status,     inclusion: { in: STATUSES }
  validates :start_date, presence: true
  validates :end_date,   presence: true
  validates :days, numericality: { only_integer: true, greater_than: 0 }

  before_validation :compute_days
  validate :end_after_start
  validate :no_overlap, on: :create

  scope :pending,  -> { where(status: "pending") }
  scope :approved, -> { where(status: "approved") }

  private

  def compute_days
    return if start_date.blank? || end_date.blank?
    if end_date < start_date
      self.days = 0
      return
    end
    self.days = (start_date..end_date).count { |d| (1..5).include?(d.wday) }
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
