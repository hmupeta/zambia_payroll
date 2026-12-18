class Phase1ComplianceWcfcbFilingsP16Documents < ActiveRecord::Migration[8.1]
  def change
    # WCFCB employer registration on tenants (public schema)
    add_column :tenants, :wcfcb_employer_no, :string
    add_column :tenants, :wcfcb_sector_code, :string
    add_column :tenants, :wcfcb_rate, :decimal, precision: 8, scale: 5, default: "0.005"

    # Per-payslip WCFCB employer cost + run total (tenant schema)
    add_column :payslips, :wc_employer, :decimal, precision: 12, scale: 2, default: "0.0"
    add_column :payroll_runs, :total_wc_employer, :decimal, precision: 15, scale: 2, default: "0.0"

    # Statutory filing tracker (tenant schema)
    create_table :statutory_filings do |t|
      t.references :payroll_run, null: true, foreign_key: true
      t.string   :filing_type,   null: false
      t.integer  :period_year,   null: false
      t.integer  :period_month
      t.date     :due_date,      null: false
      t.string   :status,        null: false, default: "pending"
      t.datetime :submitted_at
      t.string   :reference
      t.text     :notes
      t.timestamps
    end
    add_index :statutory_filings, [:payroll_run_id, :filing_type],
              unique: true, name: "idx_stat_filings_run_type"
    add_index :statutory_filings, :due_date
    add_index :statutory_filings, :status
  end
end
