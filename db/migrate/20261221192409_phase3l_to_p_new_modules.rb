class Phase3lToPNewModules < ActiveRecord::Migration[8.1]
  def change
    create_table :training_records do |t|
      t.references :employee, null: false, foreign_key: true
      t.string   :title,           null: false
      t.string   :provider
      t.string   :category,        null: false, default: "technical"
      t.date     :start_date,      null: false
      t.date     :end_date
      t.decimal  :hours,           precision: 6,  scale: 2
      t.decimal  :cost,            precision: 12, scale: 2
      t.string   :status,          null: false, default: "planned"
      t.string   :certificate_ref
      t.text     :notes
      t.timestamps
    end
    add_index :training_records, [:employee_id, :start_date]
    add_index :training_records, :status
    add_index :training_records, :category

    create_table :disciplinary_cases do |t|
      t.references :employee, null: false, foreign_key: true
      t.string   :case_type,              null: false, default: "disciplinary"
      t.string   :category,               null: false, default: "misconduct"
      t.string   :employment_code_section
      t.text     :description,            null: false
      t.date     :incident_date
      t.datetime :reported_at,            null: false
      t.string   :status,                 null: false, default: "reported"
      t.string   :severity
      t.datetime :decided_at
      t.text     :decision
      t.date     :appeal_deadline
      t.text     :appeal_decision
      t.datetime :closed_at
      t.timestamps
    end
    add_index :disciplinary_cases, :status
    add_index :disciplinary_cases, :case_type
    add_index :disciplinary_cases, [:employee_id, :status]

    create_table :disciplinary_actions do |t|
      t.references :disciplinary_case, null: false, foreign_key: true
      t.string   :action_type,    null: false
      t.date     :effective_from, null: false
      t.date     :effective_to
      t.text     :notes
      t.timestamps
    end

    create_table :grievance_meetings do |t|
      t.references :disciplinary_case, null: false, foreign_key: true
      t.datetime :scheduled_at, null: false
      t.string   :attendees
      t.text     :notes
      t.string   :outcome
      t.timestamps
    end
    add_index :grievance_meetings, :scheduled_at

    create_table :onboarding_checklists do |t|
      t.references :employee, null: false, foreign_key: true, index: { unique: true }
      t.date     :hire_date,          null: false
      t.date     :probation_end_date
      t.string   :status,             null: false, default: "in_progress"
      t.datetime :completed_at
      t.timestamps
    end
    add_index :onboarding_checklists, :status

    create_table :onboarding_tasks do |t|
      t.references :onboarding_checklist, null: false, foreign_key: true
      t.string   :category,         null: false, default: "hr"
      t.string   :title,            null: false
      t.text     :description
      t.string   :assigned_to_role
      t.date     :due_date
      t.datetime :completed_at
      t.bigint   :completed_by_id
      t.timestamps
    end
    add_index :onboarding_tasks, [:onboarding_checklist_id, :completed_at], name: "idx_onboarding_pending"

    add_column :tenants, :parent_tenant_id, :bigint
    add_index  :tenants, :parent_tenant_id

    create_table :intercompany_allocations do |t|
      t.bigint  :parent_tenant_id,      null: false
      t.bigint  :subsidiary_tenant_id,  null: false
      t.integer :period_year,           null: false
      t.integer :period_month,          null: false
      t.string  :service_description,   null: false
      t.string  :basis,                 null: false, default: "flat"
      t.decimal :amount,                precision: 15, scale: 2, null: false
      t.text    :notes
      t.timestamps
    end
    add_index :intercompany_allocations, [:parent_tenant_id, :period_year, :period_month], name: "idx_intercompany_period"
    add_index :intercompany_allocations, :subsidiary_tenant_id

    add_column :payroll_settings, :sdl_training_budget_pct, :decimal, precision: 5, scale: 2, default: "20.0", null: false
  end
end
