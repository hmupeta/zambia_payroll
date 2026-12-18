class Phase2bMobileMoneyWebhooksRetryGlReminders < ActiveRecord::Migration[8.1]
  def change
    # Tenant payout gateway settings (public schema)
    add_column :tenants, :payout_provider, :string, default: "sandbox"
    add_column :tenants, :payout_base_url, :string
    add_column :tenants, :payout_api_key, :string
    add_column :tenants, :payout_api_secret, :string
    add_column :tenants, :payout_webhook_secret, :string
    add_column :tenants, :mobile_money_enabled, :boolean, null: false, default: false

    # Employee payout method (tenant schema)
    add_column :employees, :payment_method, :string, null: false, default: "bank"
    add_column :employees, :mobile_money_provider, :string
    add_column :employees, :mobile_money_number, :string

    # Disbursement batch/line extensions (tenant schema)
    add_column :disbursement_batches, :channel, :string, null: false, default: "bank_file"
    add_column :disbursement_batches, :parent_batch_id, :bigint
    add_column :disbursement_batches, :submitted_at, :datetime
    add_column :disbursement_batches, :provider_batch_ref, :string
    add_index  :disbursement_batches, :parent_batch_id

    add_column :disbursement_lines, :provider_txn_id, :string
    add_column :disbursement_lines, :payment_method, :string, null: false, default: "bank"
    add_column :disbursement_lines, :wallet_number, :string
    add_column :disbursement_lines, :attempt, :integer, null: false, default: 1

    # Webhook event log (tenant schema)
    create_table :webhook_events do |t|
      t.string   :provider,     null: false
      t.string   :event_id,     null: false
      t.string   :reference
      t.string   :status
      t.jsonb    :payload,      null: false, default: {}
      t.datetime :processed_at
      t.timestamps
    end
    add_index :webhook_events, [:provider, :event_id], unique: true, name: "idx_webhook_events_provider_event"
    add_index :webhook_events, :reference
  end
end
