class WhatsappMessage < ApplicationRecord
  # Tenant-scoped. Append-only audit of in/out messages.

  DIRECTIONS = %w[in out].freeze

  belongs_to :employee, optional: true
  belongs_to :whatsapp_session, optional: true

  validates :direction, inclusion: { in: DIRECTIONS }
  validates :body, presence: true
  validates :provider, presence: true
  validates :phone_number, presence: true
end
