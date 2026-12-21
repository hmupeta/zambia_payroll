class WhatsappSession < ApplicationRecord
  # Tenant-scoped.

  belongs_to :employee
  has_many :whatsapp_messages, dependent: :destroy

  validates :phone_number, presence: true, uniqueness: true
end
