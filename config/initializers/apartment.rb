# frozen_string_literal: true

require 'apartment/elevators/subdomain'

Apartment.configure do |config|
  # Required: isolation strategy for PostgreSQL schema-per-tenant
  config.tenant_strategy = :schema

  # Required: callable that returns tenant schema names.
  # The Tenant model doesn't exist yet, so this resolves to [] until it does.
  config.tenants_provider = -> { Tenant.pluck(:subdomain) }

  # Optional for :schema (auto-defaults to 'public'), but explicit is fine.
  config.default_tenant = 'public'
  config.check_pending_migrations = false unless Rails.env.production?
end

# Route requests to tenants by subdomain.
Rails.application.config.middleware.use(Apartment::Elevators::Subdomain)