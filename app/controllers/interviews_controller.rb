class InterviewsController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_hr!
  before_action :set_tenant
  before_action :set_interview, only: [:update]

  def new
    @candidate = Candidate.find(params[:candidate_id])
    @interview = @candidate.interviews.new(scheduled_at: 1.day.from_now.change(hour: 10, min: 0), duration_minutes: 60, mode: "in_person")
  end

  def create
    @candidate = Candidate.find(params[:candidate_id])
    @interview = @candidate.interviews.new(interview_params)
    if @interview.save
      redirect_to candidate_path(@candidate), notice: "Interview scheduled for #{@interview.scheduled_at.strftime('%a %d %b %H:%M')}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    outcome = params[:outcome].to_s
    if Interview::OUTCOMES.include?(outcome) && outcome != "pending"
      @interview.update!(outcome: outcome, conducted_at: Time.current)
      redirect_to candidate_path(@interview.candidate), notice: "Interview marked #{outcome.humanize.downcase}."
    else
      redirect_to candidate_path(@interview.candidate), alert: "Invalid outcome."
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

  def set_interview
    @interview = Interview.find(params[:id])
  end

  def interview_params
    params.require(:interview).permit(:scheduled_at, :duration_minutes, :interviewer_name, :mode, :notes)
  end
end
