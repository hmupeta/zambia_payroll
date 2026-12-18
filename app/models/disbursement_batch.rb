class DisbursementBatch < ApplicationRecord
  STATUSES = %w[generated uploaded submitted paid partially_paid failed].freeze

  belongs_to :payroll_run
  belongs_to :uploaded_by, class_name: "User", optional: true
  has_many :lines, class_name: "DisbursementLine", dependent: :destroy

  validates :bank_key, presence: true
  validates :filename, presence: true
  validates :status, inclusion: { in: STATUSES }

  scope :for_run, ->(run) { where(payroll_run_id: run.id) }

  def can_regenerate?
    status == "generated"
  end

  def paid_lines;   lines.where(status: "paid"); end
  def failed_lines; lines.where(status: "failed"); end
  def pending_lines; lines.where(status: "pending"); end

  def mark_uploaded!(user:, reference: nil)
    update!(
      status: "uploaded",
      uploaded_at: Time.current,
      uploaded_by_id: user&.id,
      bank_reference: reference
    )
  end

  def badge_class
    case status
    when "paid" then "bg-green-100 text-green-800 border-green-300"
    when "partially_paid" then "bg-amber-100 text-amber-800 border-amber-300"
    when "failed" then "bg-red-100 text-red-700 border-red-300"
    when "uploaded", "submitted" then "bg-sky-100 text-sky-800 border-sky-300"
    else "bg-gray-100 text-gray-700 border-gray-300"
    end
  end
end
