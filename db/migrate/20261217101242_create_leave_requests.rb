class CreateLeaveRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :leave_requests do |t|
      t.references :employee, null: false, foreign_key: true
      t.string   :leave_type,    null: false, default: "annual"
      t.date     :start_date,    null: false
      t.date     :end_date,      null: false
      t.integer  :days,          null: false, default: 0
      t.text     :reason
      t.string   :status,        null: false, default: "pending"
      t.integer  :decided_by_id
      t.datetime :decided_at
      t.text     :decision_note
      t.timestamps
    end

    add_index :leave_requests, [:employee_id, :status]
    add_index :leave_requests, :start_date
  end
end
