class WebhookEvent < ApplicationRecord
  # Tenant-scoped.
  validates :provider, presence: true
  validates :event_id, presence: true, uniqueness: { scope: :provider }
end
