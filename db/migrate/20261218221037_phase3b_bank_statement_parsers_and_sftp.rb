class Phase3bBankStatementParsersAndSftp < ActiveRecord::Migration[8.1]
  def change
    add_column :tenants, :sftp_host,         :string
    add_column :tenants, :sftp_port,         :integer, default: 22
    add_column :tenants, :sftp_username,     :string
    add_column :tenants, :sftp_password,     :string
    add_column :tenants, :sftp_remote_path,  :string
    add_column :tenants, :sftp_enabled,      :boolean, null: false, default: false
  end
end
