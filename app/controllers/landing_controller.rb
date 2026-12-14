class LandingController < ApplicationController
  # Apex domain (lvh.me:3000): show signup + link to existing tenant logins
  def index
    @tenants = Tenant.order(:name)
  end
end
