class CreateStatutoryParameters < ActiveRecord::Migration[8.1]
  def change
    create_table :statutory_parameters do |t|
      t.string  :code,           null: false
      t.decimal :value,          null: false, precision: 12, scale: 6
      t.date    :effective_from, null: false
      t.date    :effective_to
      t.string  :description
      t.timestamps
    end

    add_index :statutory_parameters, [:code, :effective_from], unique: true
  end
end