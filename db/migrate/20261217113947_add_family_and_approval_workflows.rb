class AddFamilyAndApprovalWorkflows < ActiveRecord::Migration[8.1]
  def change
    create_table :dependants do |t|
      t.references :employee, null: false, foreign_key: true
      t.string  :full_name, null: false
      t.string  :relationship, null: false, default: "child"
      t.date    :date_of_birth
      t.string  :gender
      t.string  :nrc_or_id
      t.string  :phone
      t.boolean :nhima_beneficiary, null: false, default: false
      t.timestamps
    end

    create_table :profile_change_requests do |t|
      t.references :employee, null: false, foreign_key: true
      t.string :request_type, null: false
      t.bigint :target_id
      t.jsonb  :payload, null: false, default: {}
      t.string :status, null: false, default: "pending"
      t.bigint :reviewed_by_id
      t.datetime :reviewed_at
      t.text   :review_note
      t.timestamps
    end
    add_index :profile_change_requests, [:employee_id, :status]

    add_column :employees, :user_id, :bigint
    add_column :employees, :line_manager_id, :bigint
    add_index  :employees, :user_id
    add_index  :employees, :line_manager_id

    add_column :leave_requests, :line_manager_id, :bigint
    add_column :leave_requests, :manager_status, :string, null: false, default: "pending"
    add_column :leave_requests, :manager_decided_by_id, :bigint
    add_column :leave_requests, :manager_decided_at, :datetime
    add_column :leave_requests, :manager_note, :text
  end
end
