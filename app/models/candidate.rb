class Candidate < ApplicationRecord
  # Tenant-scoped.

  STAGES = %w[applied screening interview offer hired rejected].freeze
  SOURCES = %w[linkedin referral walk_in agency website other].freeze

  STAGE_ORDER = {
    "applied"    => 1,
    "screening"  => 2,
    "interview"  => 3,
    "offer"      => 4,
    "hired"      => 5,
    "rejected"   => 99
  }.freeze

  belongs_to :job_requisition
  has_many :interviews, dependent: :destroy

  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :stage, inclusion: { in: STAGES }
  validates :source, inclusion: { in: SOURCES }, allow_blank: true

  before_validation :set_applied_at, on: :create

  scope :active_pipeline, -> { where(stage: %w[applied screening interview offer]) }
  scope :rejected, -> { where(stage: "rejected") }
  scope :hired, -> { where(stage: "hired") }

  def full_name
    "#{first_name} #{last_name}"
  end

  def rejected?
    stage == "rejected"
  end

  def hired?
    stage == "hired"
  end

  def terminal?
    rejected? || hired?
  end

  # Move forward one stage
  def advance_stage!
    next_stage = {
      "applied"   => "screening",
      "screening" => "interview",
      "interview" => "offer",
      "offer"     => "hired"
    }[stage]
    return false if next_stage.nil?

    attrs = { stage: next_stage }
    attrs[:hired_at] = Time.current if next_stage == "hired"
    update!(attrs)

    # If hired, set requisition's hired_candidate_id and auto-close if only 1 hire allowed
    if next_stage == "hired"
      job_requisition.update!(hired_candidate_id: id)
    end
    true
  end

  def reject!(reason = nil)
    return false if terminal?
    update!(stage: "rejected", rejected_at: Time.current, rejected_reason: reason.presence)
    true
  end

  def reopen!
    return false unless rejected?
    update!(stage: "applied", rejected_at: nil, rejected_reason: nil)
    true
  end

  private

  def set_applied_at
    self.applied_at ||= Time.current
  end
end
