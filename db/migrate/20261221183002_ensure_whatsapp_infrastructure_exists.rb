class EnsureWhatsappInfrastructureExists < ActiveRecord::Migration[8.1]
  def change
    unless column_exists?(:tenants, :whatsapp_provider)
      add_column :tenants, :whatsapp_provider, :string, default: "sandbox"
    end
    unless column_exists?(:tenants, :whatsapp_phone_number_id)
      add_column :tenants, :whatsapp_phone_number_id, :string
    end
    unless column_exists?(:tenants, :whatsapp_access_token)
      add_column :tenants, :whatsapp_access_token, :text
    end
    unless column_exists?(:tenants, :whatsapp_verify_token)
      add_column :tenants, :whatsapp_verify_token, :string
    end
    unless column_exists?(:tenants, :whatsapp_enabled)
      add_column :tenants, :whatsapp_enabled, :boolean, null: false, default: false
    end

    unless column_exists?(:employees, :whatsapp_number)
      add_column :employees, :whatsapp_number, :string
    end
    unless column_exists?(:employees, :whatsapp_verified)
      add_column :employees, :whatsapp_verified, :boolean, null: false, default: false
    end
    unless index_exists?(:employees, :whatsapp_number)
      add_index :employees, :whatsapp_number
    end

    unless table_exists?(:whatsapp_sessions)
      create_table :whatsapp_sessions do |t|
        t.references :employee, null: false, foreign_key: true
        t.string   :phone_number, null: false
        t.string   :state, default: "idle"
        t.jsonb    :context, null: false, default: {}
        t.datetime :last_active_at
        t.timestamps
      end
      add_index :whatsapp_sessions, :phone_number, unique: true
    end

    unless table_exists?(:whatsapp_messages)
      create_table :whatsapp_messages do |t|
        t.references :employee, foreign_key: true
        t.references :whatsapp_session, foreign_key: true
        t.string   :phone_number, null: false
        t.string   :direction,    null: false
        t.text     :body,         null: false
        t.string   :provider,     null: false
        t.string   :provider_message_id
        t.datetime :sent_at
        t.datetime :received_at
        t.timestamps
      end
      add_index :whatsapp_messages, :provider_message_id
      add_index :whatsapp_messages, :phone_number
    end

    unless table_exists?(:api_tokens)
      create_table :api_tokens do |t|
        t.references :employee, null: false, foreign_key: true
        t.string   :name, null: false
        t.string   :token_digest, null: false
        t.datetime :last_used_at
        t.datetime :expires_at
        t.datetime :revoked_at
        t.timestamps
      end
      add_index :api_tokens, :token_digest, unique: true
    end
  end
end
