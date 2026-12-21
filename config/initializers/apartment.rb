# frozen_string_literal: true

Apartment.configure do |config|
  config.tenant_strategy = :schema
  config.tenants_provider = -> { Tenant.pluck(:subdomain) }
  config.default_tenant = 'public'
  config.check_pending_migrations = false unless Rails.env.production?
end

# Custom elevator:
# - In dev / subdomain mode: uses request.subdomain (e.g. acme.lvh.me → "acme").
# - In production single-tenant mode: falls back to Tenant.first.subdomain at apex.
Rails.application.config.middleware.use Apartment::Elevators::Generic, ->(rack_request) {
  # FIX: Convert Rack::Request to ActionDispatch::Request to access the #subdomain method
  request = ActionDispatch::Request.new(rack_request.env)
  
  sub = request.subdomain
  if sub.present? && sub != "www"
    sub
  elsif !TenantUrl.use_subdomains?
    Tenant.first&.subdomain
  end
}