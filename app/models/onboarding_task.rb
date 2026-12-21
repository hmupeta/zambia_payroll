class OnboardingTask < ApplicationRecord
  CATEGORIES = %w[document it statutory training team hr other].freeze

  belongs_to :onboarding_checklist
  belongs_to :completed_by, class_name: "User", optional: true

  validates :category, inclusion: { in: CATEGORIES }
  validates :title, presence: true

  scope :pending,   -> { where(completed_at: nil) }
  scope :completed, -> { where.not(completed_at: nil) }

  def completed?
    completed_at.present?
  end
end
