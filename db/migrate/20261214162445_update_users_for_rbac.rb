class UpdateUsersForRbac < ActiveRecord::Migration[8.1]
  def change
    change_column_null :users, :tenant_id, true
    add_column :users, :active, :boolean, null: false, default: true
  end
end
