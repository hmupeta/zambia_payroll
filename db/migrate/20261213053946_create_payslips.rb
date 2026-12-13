class CreatePayslips < ActiveRecord::Migration[8.1]
  def change
    create_table :payslips do |t|
      t.references :payroll_run, null: false, foreign_key: true
      t.references :employee,    null: false, foreign_key: true

      # Snapshot: frozen name at calculation time so renames don't mutate history.
      t.string :employee_name, null: false
      t.string :status,        null: false, default: 'calculated'

      t.decimal :gross_pay,               precision: 12, scale: 2, null: false
      t.decimal :basic_salary,            precision: 12, scale: 2, null: false
      t.decimal :napsa_insurable_earnings, precision: 12, scale: 2, null: false
      t.decimal :napsa_employee,          precision: 12, scale: 2, null: false
      t.decimal :napsa_employer,          precision: 12, scale: 2, null: false
      t.decimal :chargeable_income,       precision: 12, scale: 2, null: false
      t.decimal :paye,                    precision: 12, scale: 2, null: false
      t.decimal :nhima_employee,          precision: 12, scale: 2, null: false
      t.decimal :nhima_employer,          precision: 12, scale: 2, null: false
      t.decimal :sdl_employer,            precision: 12, scale: 2, null: false
      t.decimal :net_pay,                 precision: 12, scale: 2, null: false

      # Full calculation trace: band lines, parameter values, deduction order.
      t.jsonb :trace, null: false, default: {}

      t.timestamps
    end

    add_index :payslips, [:payroll_run_id, :employee_id], unique: true
    add_index :payslips, :status
  end
end