require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

# ✅ FIX: Require the custom SecurityHeaders middleware before using it.
# (Adjust the path if your file is located elsewhere, e.g., "app/middleware/security_headers")
# At the very top of config/application.rb, BEFORE the module definition:
require_relative "../lib/security_headers"

module ZambiaPayroll
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # ✅ Now Rails knows what SecurityHeaders is
    #config.middleware.use SecurityHeaders
    #config.middleware.use SecureHeaders::Middleware 

    # --- Phase 4 Security Hardening ---
    config.session_store :cookie_store, key: "_zambia_payroll_session",
                         secure: Rails.env.production?,
                         httponly: true,
                         same_site: :lax,
                         expire_after: 12.hours

    if Rails.env.production?
      config.force_ssl = true
    end

    # Required by ros-apartment v4 for correct tenant context propagation
    # across threads and background jobs (e.g., PayrollRunJob).
    # Without this, a payroll job for one tenant could leak context into another.
    config.active_support.isolation_level = :fiber

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end