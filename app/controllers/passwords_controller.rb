class PasswordsController < ApplicationController
  def new
  end

  def create
    email = params[:email_address].to_s.downcase.strip

    user = if current_tenant
            current_tenant.users.active.find_by(email_address: email)
          else
            User.active.where(role: "system_admin").find_by(email_address: email)
          end

    if user
      user.generate_password_reset_token!

      # Send the email via Mailtrap (captured in sandbox inbox)
      UserMailer.password_reset(user, current_tenant).deliver_now

      redirect_to login_path,
                  notice: "If that email exists, password reset instructions have been sent."
    else
      flash.now[:alert] = "No account found for that email address in this workspace."
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @user = find_user_by_token(params[:token])
    if @user.nil? || @user.password_reset_expired?
      redirect_to new_password_reset_path, alert: "Password reset link is invalid or has expired."
    end
  end

  def update
    @user = find_user_by_token(params[:token])

    if @user.nil? || @user.password_reset_expired?
      return redirect_to new_password_reset_path, alert: "Password reset link is invalid or has expired."
    end

    if params[:password].blank? || params[:password].length < 8
      flash.now[:alert] = "Password must be at least 8 characters."
      return render :edit, status: :unprocessable_entity
    end

    if params[:password] != params[:password_confirmation]
      flash.now[:alert] = "Password confirmation does not match."
      return render :edit, status: :unprocessable_entity
    end

    @user.password = params[:password]
    @user.password_confirmation = params[:password_confirmation]
    @user.reset_password_token = nil
    @user.reset_password_sent_at = nil

    if @user.save
      redirect_to login_path, notice: "Password updated successfully. You can now sign in."
    else
      flash.now[:alert] = @user.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def find_user_by_token(token)
    return nil if token.blank?

    if current_tenant
      current_tenant.users.active.find_by(reset_password_token: token)
    else
      User.active.where(role: "system_admin").find_by(reset_password_token: token)
    end
  end
end
