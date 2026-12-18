class AuditEvent < ApplicationRecord
  # Tenant-scoped. Append-only. Never update or delete.

  validates :action, presence: true
  validates :occurred_at, presence: true

  # Block updates and deletes after creation — audit trail must be immutable.
  before_update { raise ActiveRecord::ReadOnlyRecord, "AuditEvent rows are immutable" }
  before_destroy { raise ActiveRecord::ReadOnlyRecord, "AuditEvent rows are immutable" }

  scope :recent, ->(n = 50) { order(occurred_at: :desc).limit(n) }
  scope :for_user, ->(user_id) { where(user_id: user_id) }
  scope :for_action, ->(action) { where(action: action) }
  scope :since, ->(time) { where("occurred_at >= ?", time) }

  def short_action
    action.to_s
  end
end
