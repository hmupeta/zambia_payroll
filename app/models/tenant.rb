class Tenant < ApplicationRecord
  include Apartment::Model
  pin_tenant

  has_many :users, dependent: :destroy

  # --- Multi-entity hierarchy ---
  belongs_to :parent, class_name: "Tenant", optional: true, foreign_key: :parent_tenant_id
  has_many :subsidiaries, class_name: "Tenant", foreign_key: :parent_tenant_id, dependent: :nullify

  STATUSES = %w[pending provisioning active failed suspended].freeze

  validates :name, presence: true
  validates :subdomain, presence: true, uniqueness: true
  validates :subdomain, format: {
    with: /\A[a-z][a-z0-9_]*\z/,
    message: "must start with a lowercase letter and contain only lowercase letters, digits, and underscores"
  }
  validates :status, inclusion: { in: STATUSES }
  validates :wcfcb_rate, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 0.1 }, allow_nil: true

  after_create_commit :provision_tenant_schema

  scope :active, -> { where(status: "active") }


  def root_tenant
    parent ? parent.root_tenant : self
  end

  def is_subsidiary?
    parent_tenant_id.present?
  end

  def is_parent?
    subsidiaries.exists?
  end


  private

  def provision_tenant_schema
    update_column(:status, 'provisioning')

    begin
      Apartment::Tenant.create(subdomain)
    rescue Apartment::TenantExists
      # idempotent retry
    end

    Apartment::Tenant.switch(subdomain) do
      ActiveRecord::Base.connection_pool.migration_context.migrate
    end

    update_columns(status: 'active', provisioned_at: Time.current)
    Rails.logger.info("[Tenant] Provisioned schema '#{subdomain}' for tenant #{id}")
  rescue StandardError => e
    update_column(:status, 'failed')
    Rails.logger.error(
      "[Tenant] Failed to provision schema '#{subdomain}' for tenant #{id}: " \
      "#{e.class} - #{e.message}\n#{e.backtrace.first(5).join("\n")}"
    )
  end
end
