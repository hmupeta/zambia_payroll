class UserMailer < ApplicationMailer
  default from: "no-reply@zambiapayroll.zm"

  def password_reset(user, tenant)
    @user = user
    @tenant = tenant
    @reset_url = edit_password_reset_url(token: user.reset_password_token)

    mail(
      to: user.email_address,
      subject: "Reset your #{tenant ? tenant.name : "ZambiaPayroll"} password"
    )
  end
end