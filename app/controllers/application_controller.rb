class ApplicationController < ActionController::Base
  include Auditable
  helper_method :current_user, :current_tenant, :current_employee, :apex_root_url

  private

  def current_tenant
    return @current_tenant if defined?(@current_tenant)
    subdomain = Apartment::Tenant.current
    @current_tenant = (subdomain.present? && subdomain != "public") ? Tenant.find_by(subdomain: subdomain) : nil
  end

  def current_user
    return @current_user if defined?(@current_user)
    @current_user = session[:user_id] ? User.active.find_by(id: session[:user_id]) : nil
  end

  def current_employee
    return @current_employee if defined?(@current_employee)
    @current_employee = session[:employee_portal_id] ? Employee.find_by(id: session[:employee_portal_id], portal_active: true) : nil
  end

  def apex_root_url
    # Only strip the subdomain if it matches an actual Tenant AND subdomain
    # mode is enabled. On Render's onrender.com host, "zambia-payroll" is the
    # service name (Rails treats it as a subdomain), NOT a tenant — so
    # stripping it leaves "onrender.com". Fall back to relative root_path,
    # which always stays on the current host.
    if TenantUrl.use_subdomains? &&
       request.subdomain.present? &&
       request.subdomain != "www" &&
       Tenant.exists?(subdomain: request.subdomain)
      TenantUrl.apex("/")
    else
      root_path
    end
  end

  def require_login!
    return if current_user

    session[:user_id] = nil
    redirect_to login_path, alert: "Please sign in."
  end

  def require_employee_login!
    return if current_employee

    session[:employee_portal_id] = nil
    redirect_to my_login_path, alert: "Please sign in to your employee portal."
  end

  def require_tenant_login!
    if current_user.nil? || current_tenant.nil? || current_user.system_admin? || current_user.tenant_id != current_tenant.id
      session[:user_id] = nil
      redirect_to login_path, alert: "Please sign in to your company workspace."
    end
  end

  def require_role!(*roles)
    unless current_user && roles.include?(current_user.role)
      redirect_back fallback_location: payroll_runs_path, alert: "Not authorized to perform this action."
    end
  end

  def set_tenant
    @tenant = current_tenant || Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
    render plain: "No tenant configured.", status: :not_found unless @tenant
  end
end
