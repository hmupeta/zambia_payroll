class DisciplinaryCase < ApplicationRecord
  CASE_TYPES = %w[disciplinary grievance].freeze
  CATEGORIES = %w[attendance performance misconduct insubordination safety_violation other].freeze
  STATUSES   = %w[reported investigating hearing decided appealed closed withdrawn].freeze
  SEVERITIES = %w[verbal_warning written_warning final_warning suspension dismissal].freeze

  EMPLOYMENT_CODE_SECTIONS = {
    "attendance"       => "Section 48(2)(a) — Attendance & Absence",
    "performance"      => "Section 48(2)(b) — Poor performance",
    "misconduct"       => "Section 48(2)(c) — Misconduct",
    "insubordination"  => "Section 48(2)(d) — Insubordination",
    "safety_violation" => "Section 71 — Occupational Health & Safety",
    "other"            => "Section 48 — General"
  }.freeze

  belongs_to :employee
  has_many :disciplinary_actions, dependent: :destroy
  has_many :grievance_meetings, dependent: :destroy

  validates :case_type, inclusion: { in: CASE_TYPES }
  validates :category, inclusion: { in: CATEGORIES }
  validates :status, inclusion: { in: STATUSES }
  validates :description, presence: true
  validates :reported_at, presence: true
  validates :severity, inclusion: { in: SEVERITIES }, allow_blank: true

  before_validation :set_default_section, on: :create
  before_validation :ensure_reported_at, on: :create

  scope :open, -> { where.not(status: %w[closed withdrawn]) }

  def suggested_section
    EMPLOYMENT_CODE_SECTIONS[category]
  end

  private

  def set_default_section
    self.employment_code_section ||= suggested_section
  end

  def ensure_reported_at
    self.reported_at ||= Time.current
  end
end
