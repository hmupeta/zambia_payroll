class FilingReminderMailer < ApplicationMailer
  default from: "no-reply@zambiapayroll.zm"

  def reminder(user, tenant, filings)
    @user = user
    @tenant = tenant
    @filings = filings
    @portal_url = "http://#{tenant.subdomain}.lvh.me:3000/statutory_filings"

    mail(
      to: user.email_address,
      subject: "[#{tenant.name}] #{filings.size} statutory filing(s) due or overdue"
    )
  end
end
