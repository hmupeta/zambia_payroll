class SessionsController < ApplicationController
  def new
  end

  def create
    email = params[:email_address].to_s.downcase.strip
    password = params[:password].to_s

    if current_tenant
      user = current_tenant.users.active.find_by(email_address: email)
    else
      # Apex login: allow system_admin
      user = User.active.find_by(email_address: email, role: "system_admin")
    end

    if user&.authenticate(password)
      session[:user_id] = user.id
      redirect_to user.system_admin? ? admin_paye_bands_path : payroll_runs_path,
                  notice: "Welcome back, #{user.name}."
    else
      flash.now[:alert] = "Invalid email or password."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    session[:user_id] = nil
    redirect_to login_path, notice: "Signed out."
  end
end
