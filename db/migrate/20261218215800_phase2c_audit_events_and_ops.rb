class Phase2cAuditEventsAndOps < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_events do |t|
      t.bigint   :user_id
      t.string   :user_email
      t.string   :action,       null: false
      t.string   :subject_type
      t.bigint   :subject_id
      t.string   :http_method
      t.string   :path
      t.string   :ip
      t.jsonb    :metadata,     null: false, default: {}
      t.datetime :occurred_at,  null: false
      t.timestamps
    end

    add_index :audit_events, :user_id
    add_index :audit_events, :action
    add_index :audit_events, [:subject_type, :subject_id]
    add_index :audit_events, :occurred_at
  end
end
