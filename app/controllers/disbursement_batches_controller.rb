class DisbursementBatchesController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant
  before_action :set_batch, only: [:show, :mark_uploaded, :reconcile, :reconcile_submit]

  def index
    @batches = DisbursementBatch.includes(:payroll_run).order(created_at: :desc)
  end

  def show
    @lines = @batch.lines.includes(:payslip).order(:beneficiary_name)
  end

  def mark_uploaded
    @batch.mark_uploaded!(user: current_user, reference: params[:bank_reference].presence)
    redirect_to disbursement_batch_path(@batch), notice: "Batch marked as uploaded to bank."
  end

  def reconcile
  end

  def reconcile_submit
    file = params[:file]
    if file.blank?
      return redirect_to reconcile_disbursement_batch_path(@batch), alert: "Please choose a bank statement CSV."
    end

    result = Payroll::ReconcileBankStatement.call(batch: @batch, io: file)

    notice = "Reconciliation complete: #{result.matched} line(s) matched."
    notice += " #{result.unmatched.size} unmatched." if result.unmatched.any?
    alert = result.errors.join(" ").presence
    flash[:alert] = alert if alert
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

  private

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_batch
    @batch = DisbursementBatch.includes(:payroll_run).find(params[:id])
  end
end
