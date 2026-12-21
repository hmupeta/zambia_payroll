class JobRequisitionsController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_hr!
  before_action :set_tenant
  before_action :set_requisition, only: [:show, :edit, :update, :close]

  def index
    @requisitions = JobRequisition.order(opened_at: :desc)
  end

  def show
    @candidates = @requisition.candidates.order(created_at: :desc)
    @candidates_by_stage = @candidates.group_by(&:stage)
  end

  def new
    @requisition = JobRequisition.new(opened_at: Date.current, employment_type: "permanent")
  end

  def create
    @requisition = JobRequisition.new(requisition_params)
    if @requisition.save
      redirect_to job_requisition_path(@requisition), notice: "Job requisition created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @requisition.update(requisition_params)
      redirect_to job_requisition_path(@requisition), notice: "Job requisition updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def close
    @requisition.close!
    redirect_to job_requisition_path(@requisition), notice: "Requisition closed."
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

  def set_requisition
    @requisition = JobRequisition.find(params[:id])
  end

  def requisition_params
    params.require(:job_requisition).permit(
      :title, :department, :location, :employment_type,
      :salary_min, :salary_max, :description, :requirements,
      :status, :opened_at
    )
  end
end
