class TrainingRecord < ApplicationRecord
  CATEGORIES = %w[compliance technical leadership safety other].freeze
  STATUSES   = %w[planned in_progress completed cancelled].freeze

  belongs_to :employee

  validates :title, presence: true
  validates :category, inclusion: { in: CATEGORIES }
  validates :status, inclusion: { in: STATUSES }
  validates :start_date, presence: true

  scope :for_year, ->(year) { where(start_date: Date.new(year, 1, 1)..Date.new(year, 12, 31)) }
  scope :completed, -> { where(status: "completed") }
end
