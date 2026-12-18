class UsersController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant
  before_action :authorize_manager!
  before_action :set_user, only: [:destroy, :toggle_active]

  def index
    @users = @tenant.users.order(:name)
  end

  def new
    @user = @tenant.users.new(role: "payroll_officer")
  end

  def create
    @user = @tenant.users.new(user_params)
    @user.active = true

    if @user.save
      redirect_to users_path, notice: "User #{@user.email_address} created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    if @user.id == current_user.id
      redirect_to users_path, alert: "You cannot remove yourself."
    elsif @tenant.users.where(role: "payroll_manager", active: true).count <= 1 && @user.role == "payroll_manager"
      redirect_to users_path, alert: "Cannot remove the last active Payroll Manager."
    else
      @user.destroy!
      redirect_to users_path, notice: "User removed."
    end
  end

  def toggle_active
    if @user.id == current_user.id
      return redirect_to users_path, alert: "You cannot deactivate yourself."
    end

    if @user.active? && @user.role == "payroll_manager" &&
       @tenant.users.where(role: "payroll_manager", active: true).count <= 1
      return redirect_to users_path, alert: "Cannot deactivate the last active Payroll Manager."
    end

    @user.update!(active: !@user.active)
    redirect_to users_path, notice: "User #{@user.active? ? 'activated' : 'deactivated'}."
  end

  private

  def set_tenant
    @tenant = current_tenant
  end

  def authorize_manager!
    unless current_user.can_manage_users? && !current_user.system_admin?
      redirect_to employees_path, alert: "Only the Payroll Manager (Org Admin) can manage organization users."
    end
  end

  def set_user
    @user = @tenant.users.find(params[:id])
  end

  def user_params
    params.require(:user).permit(:name, :email_address, :password, :password_confirmation, :role)
  end
end
