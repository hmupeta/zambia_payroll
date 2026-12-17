module My
  class SessionsController < ApplicationController
    before_action :ensure_tenant!

    def new
    end

    def create
      email = params[:email_address].to_s.downcase.strip
      employee = Employee.find_by(email_address: email, portal_active: true)

      if employee&.authenticate(params[:password].to_s)
        session[:employee_portal_id] = employee.id
        redirect_to my_root_path, notice: "Welcome, #{employee.first_name}."
      else
        flash.now[:alert] = "Invalid email or password."
        render :new, status: :unprocessable_entity
      end
    end

    def destroy
      session[:employee_portal_id] = nil
      redirect_to my_login_path, notice: "Signed out of employee portal."
    end

    private

    def ensure_tenant!
      unless current_tenant
        redirect_to root_path, alert: "Employee portal is available on your company workspace URL."
      end
    end
  end
end
