class CreateTenants < ActiveRecord::Migration[8.1]
  def change
    create_table :tenants do |t|
      t.string :name, null: false
      t.string :subdomain, null: false
      t.string :tpin
      t.string :napsa_employer_no
      t.string :nhima_employer_no
      t.string :status, null: false, default: 'pending'
      t.datetime :provisioned_at
      t.timestamps
    end

    add_index :tenants, :subdomain, unique: true
    add_index :tenants, :tpin
  end
end