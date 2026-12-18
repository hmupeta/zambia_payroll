class StatutoryFilingReminderJob < ApplicationJob
  queue_as :default

  def perform
    Tenant.active.find_each do |tenant|
      Apartment::Tenant.switch(tenant.subdomain) do
        filings = StatutoryFiling.where(status: %w[pending generated late])
                  .where("due_date <= ?", Date.current + 7.days)
                  .order(:due_date).to_a
        next if filings.empty?

        tenant.users.active.where(role: "payroll_manager").find_each do |user|
          FilingReminderMailer.reminder(user, tenant, filings).deliver_now
        end
      end
    end
  end
end
