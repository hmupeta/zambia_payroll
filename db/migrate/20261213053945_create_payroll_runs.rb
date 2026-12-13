class CreatePayrollRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :payroll_runs do |t|
      t.integer :period_year,  null: false
      t.integer :period_month, null: false
      t.string  :status,       null: false, default: 'draft'
      t.datetime :processed_at
      t.datetime :locked_at

      t.decimal :total_gross,           precision: 15, scale: 2, default: 0
      t.decimal :total_napsa_employee,  precision: 15, scale: 2, default: 0
      t.decimal :total_napsa_employer,  precision: 15, scale: 2, default: 0
      t.decimal :total_paye,            precision: 15, scale: 2, default: 0
      t.decimal :total_nhima_employee,  precision: 15, scale: 2, default: 0
      t.decimal :total_nhima_employer,  precision: 15, scale: 2, default: 0
      t.decimal :total_sdl_employer,    precision: 15, scale: 2, default: 0
      t.decimal :total_net,             precision: 15, scale: 2, default: 0

      t.timestamps
    end

    add_index :payroll_runs, [:period_year, :period_month], unique: true
    add_index :payroll_runs, :status
  end
end