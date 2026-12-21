class GrievanceMeeting < ApplicationRecord
  belongs_to :disciplinary_case
  validates :scheduled_at, presence: true
end
