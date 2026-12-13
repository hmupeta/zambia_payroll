class CreateEmployees < ActiveRecord::Migration[8.1]
  def change
    create_table :employees do |t|
      t.string  :first_name,   null: false
      t.string  :last_name,    null: false
      t.string  :nrc,          null: false
      t.string  :tpin
      t.string  :napsa_number
      t.string  :nhima_number

      t.decimal :basic_salary,        null: false, precision: 12, scale: 2
      t.decimal :housing_allowance,   null: false, precision: 12, scale: 2, default: 0
      t.decimal :transport_allowance, null: false, precision: 12, scale: 2, default: 0
      t.decimal :other_allowances,    null: false, precision: 12, scale: 2, default: 0
      t.decimal :overtime,            null: false, precision: 12, scale: 2, default: 0
      t.decimal :bonus,               null: false, precision: 12, scale: 2, default: 0

      t.boolean :disabled,     null: false, default: false
      t.string  :status,       null: false, default: 'active'

      t.date    :hire_date,        null: false
      t.date    :termination_date

      t.timestamps
    end

    add_index :employees, :nrc, unique: true
    add_index :employees, :tpin
    add_index :employees, :napsa_number
    add_index :employees, :status
  end
end