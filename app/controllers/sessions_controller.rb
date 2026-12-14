class SessionsController < ApplicationController
  # Runs on the tenant subdomain (e.g. acme.lvh.me:3000/login)
  def new
  end

  def create
    tenant = current_tenant
    if tenant.nil?
      redirect_to login_path, alert: "Unknown company subdomain."
      return
    end

    user = tenant.users.find_by(email_address: params[:email_address].to_s.downcase.strip)

    if user&.authenticate(params[:password])
      session[:user_id] = user.id
      redirect_to payroll_runs_path, notice: "Welcome back, #{user.name}."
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
