class DisciplinaryCasesController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_hr!
  before_action :set_tenant
  before_action :set_case, only: [:show, :edit, :update, :add_meeting, :record_decision, :close]

  def index
    @cases = DisciplinaryCase.includes(:employee).order(reported_at: :desc)
    @cases = @cases.where(case_type: params[:case_type]) if params[:case_type].present?
    @cases = @cases.where(status: params[:status]) if params[:status].present?
    @open_count = DisciplinaryCase.open.count
  end

  def show
    @actions  = @case.disciplinary_actions.order(effective_from: :desc)
    @meetings = @case.grievance_meetings.order(scheduled_at: :desc)
  end

  def new
    @case = DisciplinaryCase.new(case_type: "disciplinary", status: "reported", reported_at: Time.current, category: "misconduct")
    @employees = Employee.order(:last_name).to_a
  end

  def create
    @case = DisciplinaryCase.new(case_params)
    if @case.save
      redirect_to disciplinary_case_path(@case), notice: "Case ##{@case.id} opened."
    else
      @employees = Employee.order(:last_name).to_a
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @employees = Employee.order(:last_name).to_a
  end

  def update
    if @case.update(case_params)
      redirect_to disciplinary_case_path(@case), notice: "Case updated."
    else
      @employees = Employee.order(:last_name).to_a
      render :edit, status: :unprocessable_entity
    end
  end

  def add_meeting
    meeting = @case.grievance_meetings.new(meeting_params)
    if meeting.save
      redirect_to disciplinary_case_path(@case), notice: "Meeting recorded."
    else
      redirect_to disciplinary_case_path(@case), alert: meeting.errors.full_messages.to_sentence
    end
  end

  def record_decision
    attrs = {
      status: "decided",
      decided_at: Time.current,
      severity: params[:severity].presence || @case.severity,
      decision: params[:decision].presence,
      appeal_deadline: params[:appeal_deadline].present? ? Date.parse(params[:appeal_deadline]) : nil
    }
    if @case.update(attrs)
      if params[:action_type].present?
        @case.disciplinary_actions.create!(
          action_type: params[:action_type],
          effective_from: params[:effective_from].present? ? Date.parse(params[:effective_from]) : Date.current,
          effective_to: params[:effective_to].present? ? Date.parse(params[:effective_to]) : nil,
          notes: params[:decision].presence
        )
      end
      redirect_to disciplinary_case_path(@case), notice: "Decision recorded."
    else
      redirect_to disciplinary_case_path(@case), alert: @case.errors.full_messages.to_sentence
    end
  end

  def close
    @case.update!(status: "closed", closed_at: Time.current)
    redirect_to disciplinary_case_path(@case), notice: "Case closed."
  end

  private

  def authorize_hr!
    unless current_user.can_manage_employees?
      redirect_to payroll_runs_path, alert: "Disciplinary cases are HR-only."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_case
    @case = DisciplinaryCase.find(params[:id])
  end

  def case_params
    params.require(:disciplinary_case).permit(
      :employee_id, :case_type, :category, :employment_code_section,
      :description, :incident_date, :reported_at, :severity, :status
    )
  end

  def meeting_params
    params.require(:grievance_meeting).permit(:scheduled_at, :attendees, :outcome, :notes)
  end
end
