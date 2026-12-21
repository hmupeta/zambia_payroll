class OnboardingChecklistsController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_hr!
  before_action :set_tenant
  before_action :set_checklist, only: [:show, :complete_task, :reopen_task]

  def index
    @checklists = OnboardingChecklist.includes(:employee).order(hire_date: :desc)
    @in_progress = @checklists.select { |c| c.status == "in_progress" }
  end

  def show
    @tasks = @checklist.onboarding_tasks.order(:category, :due_date)
    @grouped = @tasks.group_by(&:category)
  end

  def complete_task
    task = @checklist.onboarding_tasks.find(params[:task_id])
    task.update!(completed_at: Time.current, completed_by_id: current_user.id)
    if @checklist.onboarding_tasks.where(completed_at: nil).count == 0
      @checklist.update!(status: "completed", completed_at: Time.current)
    end
    redirect_to onboarding_checklist_path(@checklist), notice: "Task marked complete."
  end

  def reopen_task
    task = @checklist.onboarding_tasks.find(params[:task_id])
    task.update!(completed_at: nil, completed_by_id: nil)
    @checklist.update!(status: "in_progress", completed_at: nil)
    redirect_to onboarding_checklist_path(@checklist), notice: "Task reopened."
  end

  private

  def authorize_hr!
    unless current_user.can_manage_employees?
      redirect_to payroll_runs_path, alert: "Onboarding checklists are HR-only."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_checklist
    @checklist = OnboardingChecklist.includes(:employee).find(params[:id])
  end
end
