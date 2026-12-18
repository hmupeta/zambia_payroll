class Phase2PaymentsAndReconciliation < ActiveRecord::Migration[8.1]
  def change
    create_table :disbursement_batches do |t|
      t.references :payroll_run, null: false, foreign_key: true
      t.string  :bank_key,      null: false
      t.string  :filename,      null: false
      t.string  :file_sha256
      t.decimal :total_amount,  precision: 15, scale: 2, null: false, default: 0
      t.integer :line_count,    null: false, default: 0
      t.string  :status,        null: false, default: "generated"
      t.datetime :generated_at
      t.datetime :uploaded_at
      t.bigint   :uploaded_by_id
      t.string   :bank_reference
      t.text     :notes
      t.timestamps
    end
    add_index :disbursement_batches, [:payroll_run_id, :bank_key], unique: true, name: "idx_batches_run_bank"

    create_table :disbursement_lines do |t|
      t.references :disbursement_batch, null: false, foreign_key: true
      t.references :payslip,            null: false, foreign_key: true
      t.string  :beneficiary_name, null: false
      t.string  :account_number
      t.string  :bank_name
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string  :reference,    null: false
      t.string  :status,       null: false, default: "pending"
      t.string  :bank_txn_ref
      t.string  :failure_reason
      t.datetime :paid_at
      t.timestamps
    end
    add_index :disbursement_lines, :reference, unique: true
    add_index :disbursement_lines, :status

    add_column :payroll_settings, :gl_mappings, :jsonb, null: false, default: {}
  end
end
