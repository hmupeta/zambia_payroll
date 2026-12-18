class NotificationMailer < ApplicationMailer
  default from: "no-reply@zambiapayroll.zm"

  def notify(to:, subject:, title:, lines:, link_text: nil, link_url: nil)
    @title = title
    @lines = lines
    @link_text = link_text
    @link_url = link_url
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    mail(to: to, subject: subject)
  end
end
