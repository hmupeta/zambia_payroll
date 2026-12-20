module TenantUrl
  # APP_DOMAIN must be set in production (Render env).
  # Defaults to lvh.me for local dev.
  def self.base_domain
    ENV.fetch("APP_DOMAIN", "lvh.me")
  end

  def self.protocol
    Rails.env.production? ? "https" : "http"
  end

  def self.port_suffix
    Rails.env.production? ? "" : ":3000"
  end

  # Subdomains are used in dev/test. In production they only work with a
  # wildcard-capable custom domain (not onrender.com).
  def self.use_subdomains?
    return true if Rails.env.development? || Rails.env.test?
    ENV.fetch("USE_TENANT_SUBDOMAINS", "false") == "true"
  end

  def self.for(tenant, path = "")
    if use_subdomains?
      sub = tenant.respond_to?(:subdomain) ? tenant.subdomain : tenant.to_s
      "#{protocol}://#{sub}.#{base_domain}#{port_suffix}#{path}"
    else
      "#{protocol}://#{base_domain}#{port_suffix}#{path}"
    end
  end

  def self.apex(path = "")
    "#{protocol}://#{base_domain}#{port_suffix}#{path}"
  end
end
