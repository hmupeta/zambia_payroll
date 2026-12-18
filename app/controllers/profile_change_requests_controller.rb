class ProfileChangeRequestsController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant
  before_action :authorize_reviewer!
  before_action :set_request, only: [:show, :approve, :reject]

  def index
    @requests = ProfileChangeRequest.includes(:employee, :reviewed_by).order(created_at: :desc)
    @pending_count = ProfileChangeRequest.pending.count
  end

  def show
  end

  def approve
    unless @request.status == "pending"
      return redirect_to profile_change_request_path(@request), alert: "Already #{@request.status}."
    end

    Hr::ApplyProfileChange.call(@request)
    @request.update!(
      status: "approved",
      reviewed_by_id: current_user.id,
      reviewed_at: Time.current,
      review_note: params[:note].presence
    )
    Notifications.dispatch(:profile_change_decided, request: @request)
    redirect_to profile_change_request_path(@request), notice: "Change request approved and applied."
  rescue StandardError => e
    redirect_to profile_change_request_path(@request), alert: "Could not apply change: #{e.message}"
  end

  def reject
    unless @request.status == "pending"
      return redirect_to profile_change_request_path(@request), alert: "Already #{@request.status}."
    end

    @request.update!(
      status: "rejected",
      reviewed_by_id: current_user.id,
      reviewed_at: Time.current,
      review_note: params[:note].presence || "Rejected"
    )
    Notifications.dispatch(:profile_change_decided, request: @request)
    redirect_to profile_change_request_path(@request), alert: "Change request rejected."
  end

  private

  def authorize_reviewer!
    unless current_user&.can_approve_profile_changes?
      redirect_to payroll_runs_path, alert: "Only HR or Payroll Managers can review profile changes."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_request
    @request = ProfileChangeRequest.includes(:employee, :reviewed_by).find(params[:id])
  end
end
