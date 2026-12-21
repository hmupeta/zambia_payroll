class JobRequisition < ApplicationRecord
  # Tenant-scoped.

  STATUSES = %w[open on_hold closed].freeze
  EMPLOYMENT_TYPES = %w[permanent temporary casual contract].freeze

  has_many :candidates, dependent: :destroy

  validates :title, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :employment_type, inclusion: { in: EMPLOYMENT_TYPES }
  validates :opened_at, presence: true
  validate  :salary_range

  scope :open,   -> { where(status: "open") }
  scope :closed, -> { where(status: "closed") }

  def candidate_count_by_stage
    candidates.group(:stage).count
  end

  def total_candidates
    candidates.count
  end

  def hired_candidate
    hired_candidate_id.present? ? candidates.find_by(id: hired_candidate_id) : nil
  end

  def close!
    update!(status: "closed", closed_at: Date.current)
  end

  private

  def salary_range
    return if salary_min.blank? || salary_max.blank?
    if salary_max < salary_min
      errors.add(:salary_max, "must be greater than or equal to salary_min")
    end
  end
end
