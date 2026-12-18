class PayrollSettingsController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant

  def show
    @setting = PayrollSetting.current
  end

  def edit
    authorize_manager!
    @setting = PayrollSetting.current
  end

  def update
    authorize_manager!
    @setting = PayrollSetting.current

    if @setting.update(setting_params)
      redirect_to payroll_settings_path, notice: "Payroll settings updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def authorize_manager!
    unless current_user.can_manage_payroll_settings?
      redirect_to payroll_settings_path, alert: "Only the Payroll Manager can edit payroll settings."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def setting_params
    params.require(:payroll_setting).permit(
      :default_cutoff_day, :default_payment_day, :currency, :require_maker_checker
    )
  end
end
