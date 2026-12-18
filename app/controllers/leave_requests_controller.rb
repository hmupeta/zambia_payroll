class LeaveRequestsController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant
  before_action :authorize_leave_approver!
  before_action :set_leave_request, only: [:show, :approve, :reject]

  def index
    @status = params[:status].presence
    scope = LeaveRequest.includes(:employee).order(created_at: :desc)
    scope = scope.where(status: @status) if @status.present? && LeaveRequest::STATUSES.include?(@status)
    @leave_requests = scope
    @pending_count = LeaveRequest.where(status: "pending").count
  end

  def show
  end

  def approve
    if @leave_request.status != "pending"
      return redirect_to leave_request_path(@leave_request), alert: "Request already #{@leave_request.status}."
    end

    @leave_request.update!(
      status: "approved",
      decided_by_id: current_user.id,
      decided_at: Time.current,
      decision_note: params[:note].presence
    )
    Notifications.dispatch(:leave_decided, leave_request: @leave_request)
    redirect_to leave_request_path(@leave_request), notice: "Leave request approved."
  end

  def reject
    if @leave_request.status != "pending"
      return redirect_to leave_request_path(@leave_request), alert: "Request already #{@leave_request.status}."
    end

    @leave_request.update!(
      status: "rejected",
      decided_by_id: current_user.id,
      decided_at: Time.current,
      decision_note: params[:note].presence || "Rejected"
    )
    Notifications.dispatch(:leave_decided, leave_request: @leave_request)
    redirect_to leave_request_path(@leave_request), alert: "Leave request rejected."
  end

  private

  def authorize_leave_approver!
    unless current_user&.can_approve_leave?
      redirect_to payroll_runs_path, alert: "Only HR or Payroll Managers can review leave requests."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_leave_request
    @leave_request = LeaveRequest.includes(:employee).find(params[:id])
  end
end
