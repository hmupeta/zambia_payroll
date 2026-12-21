class DisciplinaryAction < ApplicationRecord
  ACTION_TYPES = %w[verbal_warning written_warning final_warning suspension dismissal].freeze
  belongs_to :disciplinary_case
  validates :action_type, inclusion: { in: ACTION_TYPES }
  validates :effective_from, presence: true
end
