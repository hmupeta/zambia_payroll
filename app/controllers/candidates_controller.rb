class CandidatesController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_hr!
  before_action :set_tenant
  before_action :set_candidate, only: [:show, :advance_stage, :reject, :reopen]

  def new
    @requisition = JobRequisition.find(params[:job_requisition_id])
    @candidate = @requisition.candidates.new
  end

  def create
    @requisition = JobRequisition.find(params[:job_requisition_id])
    @candidate = @requisition.candidates.new(candidate_params)
    if @candidate.save
      redirect_to candidate_path(@candidate), notice: "Candidate added to pipeline."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @interviews = @candidate.interviews.order(scheduled_at: :desc)
  end

  def advance_stage
    if @candidate.advance_stage!
      redirect_to candidate_path(@candidate), notice: "Candidate moved to #{@candidate.stage.humanize}."
    else
      redirect_to candidate_path(@candidate), alert: "Cannot advance from #{@candidate.stage.humanize}."
    end
  end

  def reject
    reason = params[:reason].presence
    if @candidate.reject!(reason)
      redirect_to candidate_path(@candidate), alert: "Candidate rejected."
    else
      redirect_to candidate_path(@candidate), alert: "Cannot reject a terminal candidate."
    end
  end

  def reopen
    if @candidate.reopen!
      redirect_to candidate_path(@candidate), notice: "Candidate reopened."
    else
      redirect_to candidate_path(@candidate), alert: "Cannot reopen this candidate."
    end
  end

  private

  def authorize_hr!
    unless current_user.can_manage_employees?
      redirect_to payroll_runs_path, alert: "Recruitment is only available to HR and Payroll staff."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_candidate
    @candidate = Candidate.find(params[:id])
  end

  def candidate_params
    params.require(:candidate).permit(:first_name, :last_name, :email, :phone, :nrc, :source, :notes)
  end
end
