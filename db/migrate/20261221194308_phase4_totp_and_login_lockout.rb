class Phase4TotpAndLoginLockout < ActiveRecord::Migration[8.1]
  def change
    unless column_exists?(:users, :totp_secret)
      add_column :users, :totp_secret, :string
    end
    unless column_exists?(:users, :totp_enabled)
      add_column :users, :totp_enabled, :boolean, null: false, default: false
    end
    unless column_exists?(:users, :totp_backup_codes)
      add_column :users, :totp_backup_codes, :jsonb, null: false, default: []
    end
    unless column_exists?(:users, :failed_login_attempts)
      add_column :users, :failed_login_attempts, :integer, null: false, default: 0
    end
    unless column_exists?(:users, :locked_until)
      add_column :users, :locked_until, :datetime
    end
  end
end
