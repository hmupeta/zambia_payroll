class LandingController < ApplicationController
  # Apex domain: show signup + link to existing tenant logins
  def index
    @tenants = Tenant.order(:name)
  end
end
