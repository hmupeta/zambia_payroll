class TrainingRecordsController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_hr!
  before_action :set_tenant
  before_action :set_record, only: [:edit, :update, :destroy]

  def index
    @records = TrainingRecord.includes(:employee).order(start_date: :desc)
    @records = @records.where(employee_id: params[:employee_id]) if params[:employee_id].present?
    @records = @records.where(status: params[:status]) if params[:status].present?

    @employees = Employee.order(:last_name).to_a
    year = Date.current.year
    @sdl_paid_ytd       = PayrollRun.where(period_year: year, status: %w[approved locked]).sum(:total_sdl_employer).to_d
    @sdl_training_budget = (@sdl_paid_ytd * PayrollSetting.current.sdl_training_budget_pct / 100).to_d.round(2)
    @training_spend_ytd = TrainingRecord.for_year(year).sum(:cost).to_d
    @hours_ytd          = TrainingRecord.for_year(year).sum(:hours).to_d
  end

  def new
    @record = TrainingRecord.new(employee_id: params[:employee_id], start_date: Date.current, status: "planned", category: "technical")
    @employees = Employee.order(:last_name).to_a
  end

  def create
    @record = TrainingRecord.new(record_params)
    if @record.save
      redirect_to training_records_path, notice: "Training record added."
    else
      @employees = Employee.order(:last_name).to_a
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @employees = Employee.order(:last_name).to_a
  end

  def update
    if @record.update(record_params)
      redirect_to training_records_path, notice: "Training record updated."
    else
      @employees = Employee.order(:last_name).to_a
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @record.destroy!
    redirect_to training_records_path, notice: "Training record removed."
  end

  private

  def authorize_hr!
    unless current_user.can_manage_employees?
      redirect_to payroll_runs_path, alert: "Training records are HR-only."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_record
    @record = TrainingRecord.find(params[:id])
  end

  def record_params
    params.require(:training_record).permit(
      :employee_id, :title, :provider, :category, :start_date, :end_date,
      :hours, :cost, :status, :certificate_ref, :notes
    )
  end
end
