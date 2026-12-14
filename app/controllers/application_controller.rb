class ApplicationController < ActionController::Base
  helper_method :current_user, :current_tenant

  private

  def current_tenant
    return @current_tenant if defined?(@current_tenant)
    subdomain = Apartment::Tenant.current
    @current_tenant = (subdomain.present? && subdomain != "public") ? Tenant.find_by(subdomain: subdomain) : nil
  end

  def current_user
    return @current_user if defined?(@current_user)
    @current_user = session[:user_id] ? User.find_by(id: session[:user_id]) : nil
  end

  def require_login!
    return if current_user && current_tenant && current_user.tenant_id == current_tenant.id

    session[:user_id] = nil
    redirect_to login_path, alert: "Please sign in to your company workspace."
  end

  # Used by controller before_action :set_tenant
  def set_tenant
    @tenant = current_tenant || Tenant.first
    render plain: "No tenant configured.", status: :not_found unless @tenant
  end
end
