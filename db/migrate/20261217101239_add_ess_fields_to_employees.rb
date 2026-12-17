class AddEssFieldsToEmployees < ActiveRecord::Migration[8.1]
  def change
    add_column :employees, :email_address, :string
    add_column :employees, :password_digest, :string
    add_column :employees, :portal_active, :boolean, null: false, default: false
    add_index  :employees, :email_address, unique: true
  end
end
