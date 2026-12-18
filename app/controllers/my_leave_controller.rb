class MyLeaveController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant
  before_action :set_linked_employee!

  def index
    @leave_requests = @employee.leave_requests.order(created_at: :desc)
    @balance = Hr::LeaveBalance.call(@employee)
  end

  def new
    @leave_request = @employee.leave_requests.new(
      leave_type: "annual",
      start_date: Date.current,
      end_date: Date.current
    )
    @balance = Hr::LeaveBalance.call(@employee)
  end

  def create
    @leave_request = @employee.leave_requests.new(leave_params.merge(status: "pending"))
    if @leave_request.save
      redirect_to my_leave_index_path, notice: "Your leave request was submitted."
    else
      @balance = Hr::LeaveBalance.call(@employee)
      render :new, status: :unprocessable_entity
    end
  end

  def cancel
    lr = @employee.leave_requests.find(params[:id])
    if lr.status == "pending"
      lr.update!(status: "cancelled")
      redirect_to my_leave_index_path, notice: "Leave request cancelled."
    else
      redirect_to my_leave_index_path, alert: "Only pending requests can be cancelled."
    end
  end

  private

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_linked_employee!
    @employee = Employee.find_by(user_id: current_user.id)
    unless @employee
      redirect_to payroll_runs_path, alert: "Your staff user is not linked to an Employee record. Ask HR to link your profile."
    end
  end

  def leave_params
    params.require(:leave_request).permit(:leave_type, :start_date, :end_date, :reason)
  end
end
