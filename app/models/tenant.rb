class Tenant < ApplicationRecord
  # v4 pinning: keep this model in the shared `public` schema even when
  # a tenant context is active (e.g., inside a PayrollRunJob).
  include Apartment::Model
  pin_tenant

  STATUSES = %w[pending provisioning active failed suspended].freeze

  validates :name, presence: true
  validates :subdomain, presence: true, uniqueness: true
  validates :subdomain, format: {
    with: /\A[a-z][a-z0-9_]*\z/,
    message: "must start with a lowercase letter and contain only lowercase letters, digits, and underscores"
  }
  validates :status, inclusion: { in: STATUSES }

  # Provision the PostgreSQL schema after the tenant row is committed.
  # Using after_create_commit (not after_create) ensures the row exists before
  # Apartment attempts to create and migrate the schema.
  after_create_commit :provision_tenant_schema

  private

def provision_tenant_schema
    update_column(:status, 'provisioning')

    begin
        Apartment::Tenant.create(subdomain)
    rescue Apartment::TenantExists
        # Schema already exists — proceed to migrations (idempotent retry).
    end

    # v4 alpha16: Tenant.create creates the schema but does NOT migrate it.
    # The Migrator delegates to Tenant.switch + migration_context; doing the
    # same here is the supported path. check_pending_migrations is disabled
    # in dev/test, so the switch will not raise before migrations run.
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