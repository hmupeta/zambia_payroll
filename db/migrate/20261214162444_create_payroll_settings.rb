class CreatePayrollSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :payroll_settings do |t|
      t.integer :default_cutoff_day, null: false, default: 25
      t.integer :default_payment_day, null: false, default: 28
      t.string  :currency, null: false, default: "ZMW"
      t.boolean :require_maker_checker, null: false, default: true
      t.timestamps
    end
  end
end
