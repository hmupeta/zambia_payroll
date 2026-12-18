class DisbursementSftpUploadJob < ApplicationJob
  queue_as :default

  def perform(tenant_subdomain, batch_id)
    tenant = Tenant.find_by(subdomain: tenant_subdomain)
    return unless tenant

    Apartment::Tenant.switch(tenant_subdomain) do
      batch = DisbursementBatch.find_by(id: batch_id)
      return unless batch

      payslips = batch.lines.includes(:payslip).map(&:payslip)
      csv_data = Payroll::BankFormatters.for(batch.bank_key).call(payslips, tenant)

      result = Payroll::SftpUploader.call(batch: batch, tenant: tenant, csv_data: csv_data)

      if result.success
        batch.update!(
          status: "uploaded",
          uploaded_at: Time.current,
          bank_reference: result.remote_path
        )
        Rails.logger.info("[DisbursementSftpUploadJob] Uploaded #{batch.filename} to #{result.remote_path}")
      else
        Rails.logger.error("[DisbursementSftpUploadJob] Failed: #{result.error}")
      end
    end
  end
end
