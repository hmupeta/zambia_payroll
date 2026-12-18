class PollSubmittedDisbursementsJob < ApplicationJob
  queue_as :default

  # Backup for webhooks: check submitted batches older than 30 minutes and log warnings.
  # For real providers, this would call the provider's status endpoint per line.
  def perform
    Tenant.active.find_each do |tenant|
      Apartment::Tenant.switch(tenant.subdomain) do
        stale = DisbursementBatch.where(status: "submitted")
                                 .where("submitted_at < ?", 30.minutes.ago)
        next if stale.empty?

        Rails.logger.warn(
          "[PollSubmittedDisbursements] tenant=#{tenant.subdomain} " \
          "#{stale.count} batch(es) still in 'submitted' after 30 min — check webhook delivery."
        )
        # Real implementation: iterate lines where status='submitted', call
        # Payroll::PayoutGateways.for(tenant: tenant, batch: batch).fetch_status(line)
        # and update via Payroll::WebhookProcessor.
      end
    end
  end
end
