class TotpController < ApplicationController
  before_action :require_login!

  def show
    @enabled = current_user.totp_enabled?
  end

  def setup
    secret = ROTP::Base32.random
    session[:totp_setup_secret] = secret
    issuer = current_user.tenant&.name || "ZambiaPayroll"
    provisioning_uri = ROTP::TOTP.new(secret, issuer: issuer).provisioning_uri(current_user.email_address)

    @secret_b32 = secret
    @provisioning_uri = provisioning_uri
    require "rqrcode"
    @qr_svg = RQRCode::QRCode.new(provisioning_uri).as_svg(module_size: 6, use_path: true)
  end

  def confirm_setup
    code   = params[:otp_code].to_s.strip
    secret = session[:totp_setup_secret]
    issuer = current_user.tenant&.name || "ZambiaPayroll"

    if secret.blank?
      return redirect_to totp_path, alert: "Setup session expired. Start again."
    end

    if ROTP::TOTP.new(secret, issuer: issuer).verify(code, drift: 30).present?
      codes = Array.new(10) { SecureRandom.hex(4).upcase }
      current_user.update!(
        totp_secret: secret,
        totp_enabled: true,
        totp_backup_codes: codes.map { |c| Digest::SHA256.hexdigest(c) }
      )
      session.delete(:totp_setup_secret)
      flash[:recovery_codes] = codes
      redirect_to totp_path, notice: "2FA enabled. Save your recovery codes — they will not be shown again."
    else
      @secret_b32 = secret
      flash.now[:alert] = "Invalid code. Please try again."
      render :setup, status: :unprocessable_entity
    end
  end

  def disable
    current_user.disable_totp!
    redirect_to totp_path, notice: "2FA disabled."
  end
end
