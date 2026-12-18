class Dependant < ApplicationRecord
  RELATIONSHIPS = %w[spouse child parent sibling other].freeze

  belongs_to :employee

  validates :full_name, presence: true
  validates :relationship, inclusion: { in: RELATIONSHIPS }
end
