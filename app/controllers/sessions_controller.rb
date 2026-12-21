class SessionsController < ApplicationController
  def new
  end

  def create
    email    = params[:email_address].to_s.downcase.strip
    password = params[:password].to_s
    otp_code = params[:otp_code].to_s.strip

    user = find_user_for_login(email)

    if user.nil?
      flash.now[:alert] = "Invalid email or password."
      return render :new, status: :unprocessable_entity
    end

    if user.locked?
      flash.now[:alert] = "Account locked. Try again after #{user.locked_until.strftime('%H:%M')}."
      return render :new, status: :unprocessable_entity
    end

    unless user.authenticate(password)
      user.record_failed_login!
      flash.now[:alert] = "Invalid email or password."
      return render :new, status: :unprocessable_entity
    end

    if user.totp_enabled?
      if otp_code.blank?
        flash.now[:alert] = "Enter the 6-digit code from your authenticator app."
        return render :new, status: :unprocessable_entity
      end

      unless user.verify_totp(otp_code) || user.consume_recovery_code(otp_code)
        user.record_failed_login!
        flash.now[:alert] = "Invalid 2FA code."
        return render :new, status: :unprocessable_entity
      end
    end

    user.record_successful_login!
    reset_session
    session[:user_id] = user.id

    redirect_to user.system_admin? ? admin_paye_bands_path : dashboard_path,
                notice: "Welcome back, #{user.name}."
  end

  def destroy
    reset_session
    redirect_to login_path, notice: "Signed out."
  end

  private

  def find_user_for_login(email)
    if current_tenant
      current_tenant.users.active.find_by(email_address: email) ||
        User.active.where(role: "system_admin").find_by(email_address: email)
    else
      User.active.where(role: "system_admin").find_by(email_address: email)
    end
  end
end
