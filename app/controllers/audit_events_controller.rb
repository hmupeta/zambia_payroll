class AuditEventsController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_auditor!
  before_action :set_tenant

  def index
    @action_filter = params[:action_name].presence
    @user_filter   = params[:user_id].presence

    scope = AuditEvent.order(occurred_at: :desc)
    scope = scope.where("action LIKE ?", "%#{@action_filter}%") if @action_filter.present?
    scope = scope.where(user_id: @user_filter) if @user_filter.present?
    @events = scope.limit(200)

    @actions = AuditEvent.distinct.order(:action).pluck(:action)
    @users   = AuditEvent.where.not(user_id: nil).distinct.pluck(:user_id, :user_email)
  end

  private

  def authorize_auditor!
    unless current_user&.can_approve_payroll? || current_user&.payroll_manager?
      redirect_to payroll_runs_path, alert: "Only Payroll Manager / System Admin can view the audit log."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end
end
