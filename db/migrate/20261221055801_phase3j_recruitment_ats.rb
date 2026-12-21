class Phase3jRecruitmentAts < ActiveRecord::Migration[8.1]
  def change
    create_table :job_requisitions do |t|
      t.string   :title,             null: false
      t.string   :department
      t.string   :location
      t.string   :employment_type,   null: false, default: "permanent"
      t.decimal  :salary_min, precision: 12, scale: 2
      t.decimal  :salary_max, precision: 12, scale: 2
      t.text     :description
      t.text     :requirements
      t.string   :status,            null: false, default: "open"
      t.date     :opened_at,         null: false
      t.date     :closed_at
      t.bigint   :hired_candidate_id
      t.timestamps
    end
    add_index :job_requisitions, :status
    add_index :job_requisitions, :opened_at

    create_table :candidates do |t|
      t.references :job_requisition, null: false, foreign_key: true
      t.string   :first_name, null: false
      t.string   :last_name,  null: false
      t.string   :email
      t.string   :phone
      t.string   :nrc
      t.string   :stage,      null: false, default: "applied"
      t.string   :source
      t.text     :notes
      t.datetime :applied_at
      t.datetime :rejected_at
      t.datetime :hired_at
      t.text     :rejected_reason
      t.timestamps
    end
    add_index :candidates, :stage
    add_index :candidates, [:job_requisition_id, :stage]

    create_table :interviews do |t|
      t.references :candidate, null: false, foreign_key: true
      t.datetime :scheduled_at,      null: false
      t.integer  :duration_minutes,  null: false, default: 60
      t.string   :interviewer_name
      t.string   :mode,              null: false, default: "in_person"
      t.text     :notes
      t.string   :outcome,           null: false, default: "pending"
      t.datetime :conducted_at
      t.timestamps
    end
    add_index :interviews, :scheduled_at
    add_index :interviews, :outcome
  end
end
