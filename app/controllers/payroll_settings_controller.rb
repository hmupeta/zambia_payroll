class PayrollSettingsController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant

  def show
    @setting = PayrollSetting.current
    @gl_keys = PayrollSetting::GL_KEYS
    @gl_map = @setting.gl_map
  end

  def edit
    authorize_manager!
    @setting = PayrollSetting.current
    @gl_keys = PayrollSetting::GL_KEYS
    @gl_map = @setting.gl_map
  end

  def update
    authorize_manager!
    @setting = PayrollSetting.current

    attrs = setting_params
    if params[:payroll_setting][:gl_mappings].present?
      existing = (@setting.gl_mappings || {}).to_h
      attrs[:gl_mappings] = existing.merge(params[:payroll_setting][:gl_mappings].permit(*PayrollSetting::GL_KEYS).to_h)
    end

    if @setting.update(attrs)
      update_tenant_payout_settings
      redirect_to payroll_settings_path, notice: "Payroll settings updated."
    else
      @gl_keys = PayrollSetting::GL_KEYS
      @gl_map = @setting.gl_map
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def authorize_manager!
    unless current_user.can_manage_payroll_settings?
      redirect_to payroll_settings_path, alert: "Only the Payroll Manager can edit payroll settings."
    end
  end

  def update_tenant_payout_settings
    return unless params[:tenant].present?

    allowed = params[:tenant].permit(:payout_provider, :payout_base_url, :payout_api_key, :payout_api_secret, :payout_webhook_secret, :mobile_money_enabled, :sftp_host, :sftp_port, :sftp_username, :sftp_password, :sftp_remote_path, :sftp_enabled)
    @tenant.update(allowed) if allowed.present?
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def setting_params
    params.require(:payroll_setting).permit(
      :default_cutoff_day, :default_payment_day, :currency, :require_maker_checker, :standard_working_hours_per_day, :working_days_per_month, :overtime_multiplier, :auto_attendance_overtime, :bank_change_cooling_days, :skip_public_holidays_for_leave
    )
  end
end
