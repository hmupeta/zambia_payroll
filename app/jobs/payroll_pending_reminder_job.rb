class PayrollPendingReminderJob < ApplicationJob
  queue_as :default

  # Reminds Payroll Managers about runs awaiting approval for more than 24 hours.
  def perform
    Tenant.active.find_each do |tenant|
      Apartment::Tenant.switch(tenant.subdomain) do
        pending = PayrollRun.where(status: "pending_approval")
                            .where("submitted_at < ?", 24.hours.ago)
        next if pending.empty?

        tenant.users.active.where(role: "payroll_manager").find_each do |mgr|
          list = pending.map { |r| "#{r.period_year}/#{r.period_month.to_s.rjust(2, '0')}" }.join(", ")
          NotificationMailer.notify(
            to: mgr.email_address,
            subject: "[#{tenant.name}] #{pending.size} payroll run(s) awaiting your approval",
            title: "Payroll approvals pending",
            lines: ["The following payroll runs have been waiting more than 24 hours: #{list}."],
            link_text: "Open Payroll Runs",
            link_url: "http://#{tenant.subdomain}.lvh.me:3000/payroll_runs"
          ).deliver_now
        end
      end
    end
  end
end
