class CreatePayeBands < ActiveRecord::Migration[8.1]
  def change
    create_table :paye_bands do |t|
      t.integer :band_order,     null: false
      t.decimal :lower_bound,    null: false, precision: 12, scale: 2
      t.decimal :upper_bound,                precision: 12, scale: 2
      t.decimal :rate,           null: false, precision: 6,  scale: 5
      t.date    :effective_from, null: false
      t.date    :effective_to
      t.timestamps
    end

    add_index :paye_bands, [:band_order, :effective_from], unique: true
  end
end