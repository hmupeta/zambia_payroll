class ProfileChangeRequestMaterializerJob < ApplicationJob
  queue_as :default

  # Applies any deferred (cooling-period) profile change requests whose
  # effective_at has passed. Runs daily.
  def perform
    Tenant.active.find_each do |tenant|
      Apartment::Tenant.switch(tenant.subdomain) do
        due = ProfileChangeRequest.where(status: "approved", applied_at: nil)
                                  .where.not(effective_at: nil)
                                  .where("effective_at <= ?", Time.current)

        due.find_each do |req|
          begin
            Hr::ApplyProfileChange.call(req)
            Rails.logger.info("[ProfileChangeRequestMaterializer] applied req #{req.id} for tenant #{tenant.subdomain}")
          rescue StandardError => e
            Rails.logger.error("[ProfileChangeRequestMaterializer] failed req #{req.id}: #{e.class}: #{e.message}")
          end
        end
      end
    end
  end
end
