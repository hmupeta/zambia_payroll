class DisbursementBatchesController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant
  before_action :set_batch, only: [:show, :mark_uploaded, :reconcile, :reconcile_submit, :submit_to_gateway, :submit_sftp, :retry_failed, :simulate_webhook]

  def index
    @batches = DisbursementBatch.includes(:payroll_run).order(created_at: :desc)
  end

  def show
    @lines = @batch.lines.includes(:payslip).order(:beneficiary_name)
    @gateway_ready = %w[generated uploaded].include?(@batch.status)
    @failed_count = @batch.lines.where(status: %w[failed returned]).count
    @sandbox = (@tenant.payout_provider.presence || "sandbox").to_s.downcase == "sandbox"
  end

  def mark_uploaded
    @batch.mark_uploaded!(user: current_user, reference: params[:bank_reference].presence)
    redirect_to disbursement_batch_path(@batch), notice: "Batch marked as uploaded to bank."
  end

  def submit_to_gateway
    res = Payroll::DisbursementBatchSubmitter.call(batch: @batch, tenant: @tenant)
    redirect_to disbursement_batch_path(@batch),
                notice: "Submitted to gateway: #{res[:submitted]} accepted, #{res[:failed]} failed."
  rescue StandardError => e
    redirect_to disbursement_batch_path(@batch), alert: "Gateway submission failed: #{e.message}"
  end

  def retry_failed
    new_batch = Payroll::RetryFailedDisbursements.call(batch: @batch, tenant: @tenant)
    redirect_to disbursement_batch_path(new_batch),
                notice: "Retry batch created with #{new_batch.lines.count} line(s)."
  rescue StandardError => e
    redirect_to disbursement_batch_path(@batch), alert: "Retry failed: #{e.message}"
  end

  def simulate_webhook
    # Sandbox helper: marks pending/submitted lines paid via WebhookProcessor
    raise "Only available in sandbox" unless (@tenant.payout_provider.presence || "sandbox").to_s.downcase == "sandbox"

    line = @batch.lines.where(status: %w[pending submitted]).first
    if line.nil?
      return redirect_to disbursement_batch_path(@batch), alert: "No pending/submitted lines to simulate."
    end

    payload = {
      event_id: "sim-#{SecureRandom.hex(6)}",
      reference: line.reference,
      status: "paid",
      provider_txn_id: line.provider_txn_id.presence || "SBX-#{SecureRandom.hex(4).upcase}"
    }

    Payroll::WebhookProcessor.call(
      tenant: @tenant,
      provider: (@tenant.payout_provider.presence || "sandbox"),
      raw_body: payload.to_json,
      signature: nil,
      skip_signature: true
    )

    redirect_to disbursement_batch_path(@batch), notice: "Simulated paid webhook for #{line.reference}."
  end

  def reconcile
  end

  def reconcile_submit
    file = params[:file]
    if file.blank?
      return redirect_to reconcile_disbursement_batch_path(@batch), alert: "Please choose a bank statement CSV."
    end

    result = Payroll::ReconcileBankStatement.call(batch: @batch, io: file)
    notice = "Reconciliation complete (#{result.format}): #{result.matched} line(s) matched."
    notice += " #{result.unmatched.size} unmatched." if result.unmatched.any?
    flash[:alert] = result.errors.join(" ").presence
    redirect_to disbursement_batch_path(@batch), notice: notice
  rescue StandardError => e
    redirect_to reconcile_disbursement_batch_path(@batch), alert: "Reconciliation failed: #{e.message}"
  end

  def statement_template
    csv_data = CSV.generate(headers: true) do |csv|
      csv << ["reference", "status", "bank_txn_ref", "failure_reason"]
      csv << ["PAY-1-1", "paid", "TXN123456", ""]
      csv << ["PAY-1-2", "failed", "TXN123457", "Account closed"]
    end
    send_data csv_data, filename: "bank_reconciliation_template.csv", type: "text/csv"
  end

  def submit_sftp
    unless @tenant.sftp_enabled?
      return redirect_to disbursement_batch_path(@batch), alert: "SFTP is not enabled for this tenant. Configure it in Payroll Settings."
    end

    if @batch.status == "paid"
      return redirect_to disbursement_batch_path(@batch), alert: "Batch already paid."
    end

    DisbursementSftpUploadJob.perform_later(@tenant.subdomain, @batch.id)
    redirect_to disbursement_batch_path(@batch),
                notice: "SFTP upload queued for #{@batch.filename}. Refresh in a moment to see the new status."
  end

  private

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_batch
    @batch = DisbursementBatch.includes(:payroll_run).find(params[:id])
  end
end
