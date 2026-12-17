class EmployeesController < ApplicationController
  before_action :require_login!
  before_action :set_tenant
  before_action :set_employee, only: [:show, :edit, :update, :destroy]

  def index
    @employees = Employee.order(created_at: :desc)
  end

  def show
    @settlement = Hr::CalculateLeaveAndSeverance.call(@employee)
  end

  def new
    @employee = Employee.new(
      status: "active",
      nature_of_employment: "permanent",
      hire_date: Date.current,
      basic_salary: 0,
      housing_allowance: 0,
      transport_allowance: 0,
      other_allowances: 0,
      overtime: 0,
      bonus: 0,
      dependants_count: 0
    )
  end

  def create
    @employee = Employee.new(employee_params)
    if @employee.save
      redirect_to employees_path, notice: "Employee onboarded successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @employee.update(employee_params)
      redirect_to employees_path, notice: "Employee updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @employee.update!(status: "terminated", termination_date: Date.current)
    redirect_to employees_path, notice: "Employee marked as terminated."
  end

  private

  def set_tenant
    current_subdomain = Apartment::Tenant.current
    @tenant = Tenant.find_by(subdomain: current_subdomain) || Tenant.first
  end

  def set_employee
    @employee = Employee.find(params[:id])
  end

  def employee_params
    params.require(:employee).permit(
      :first_name, :last_name, :initials, :nrc, :tpin, :napsa_number, :nhima_number,
      :date_of_birth, :gender, :nationality, :marital_status,
      :residential_address, :postal_address, :passport_number, :passport_country,
      :pension_number, :previous_employment_details,
      :job_title, :nature_of_employment, :place_of_engagement, :working_hours,
      :basic_salary, :housing_allowance, :transport_allowance, :other_allowances,
      :overtime, :bonus, :disabled, :status, :hire_date, :termination_date,
      :bank_name, :bank_branch, :bank_account_number,
      :next_of_kin_name, :next_of_kin_relationship, :next_of_kin_phone, :dependants_count,
      :email_address, :password, :password_confirmation, :portal_active
    )
  end
end
