require "digest"
class PayrollRunsController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant
  before_action :set_payroll_run, only: [
    :show, :export_zra, :export_napsa, :export_nhima, :export_bank, :export_bank_for, :export_sage,
    :submit_for_approval, :approve, :reject, :lock
  ]
  before_action :require_approved_for_export!, only: [
    :export_zra, :export_napsa, :export_nhima, :export_bank, :export_bank_for
  ]

  def index
    @payroll_runs = PayrollRun.order(period_year: :desc, period_month: :desc)
    @batches_by_run = DisbursementBatch.all.group_by(&:payroll_run_id)
    @employees_count = Employee.ready_for_payroll.count
    @setting = PayrollSetting.current

    ready = Employee.ready_for_payroll.to_a
    @bank_breakdown = ready.group_by do |emp|
      (emp.respond_to?(:payout_bank_key) ? emp.payout_bank_key : Payroll::GroupPayslipsByBank.normalize_bank(emp.bank_name))
    end.transform_values(&:size)

    @missing_bank_count = ready.count do |emp|
      emp.bank_name.blank? || emp.bank_account_number.blank?
    end
  end

  def create
    unless current_user.can_run_payroll?
      return redirect_to payroll_runs_path, alert: "Only Payroll Officers or Payroll Managers can start a payroll run."
    end

    setting = PayrollSetting.current
    year  = payroll_run_params[:period_year].to_i
    month = payroll_run_params[:period_month].to_i

    @payroll_run = PayrollRun.new(
      period_year: year,
      period_month: month,
      cutoff_date: payroll_run_params[:cutoff_date].presence || Date.new(year, month, [setting.default_cutoff_day, -1].min),
      payment_date: payroll_run_params[:payment_date].presence || Date.new(year, month, [setting.default_payment_day, -1].min),
      status: "draft"
    )

    if @payroll_run.save
      if Rails.env.development?
        PayrollRunJob.perform_now(@tenant.subdomain, @payroll_run.id)
        redirect_to payroll_run_path(@payroll_run), notice: "Payroll calculated. Awaiting Payroll Manager approval."
      else
        PayrollRunJob.perform_later(@tenant.subdomain, @payroll_run.id)
        redirect_to payroll_run_path(@payroll_run), notice: "Payroll run started. Refresh shortly."
      end
    else
      redirect_to payroll_runs_path, alert: @payroll_run.errors.full_messages.to_sentence
    end
  end

  def show
    @payslips = @payroll_run.payslips.order(:employee_name)
    @bank_groups = Payroll::GroupPayslipsByBank.call(@payroll_run)
    @submitted_by = User.find_by(id: @payroll_run.submitted_by_id)
    @approved_by  = User.find_by(id: @payroll_run.approved_by_id)
    @rejected_by  = User.find_by(id: @payroll_run.rejected_by_id)
  end

  def submit_for_approval
    unless current_user.can_run_payroll?
      return redirect_to payroll_run_path(@payroll_run), alert: "Not authorized."
    end
    if @payroll_run.payslips.empty?
      return redirect_to payroll_run_path(@payroll_run), alert: "No payslips to submit."
    end

    @payroll_run.submit_for_approval!(current_user)
    Notifications.dispatch(:payroll_submitted, payroll_run: @payroll_run, actor: current_user)
    redirect_to payroll_run_path(@payroll_run), notice: "Payroll submitted for manager approval."
  end

  def approve
    unless current_user.can_approve_payroll?
      return redirect_to payroll_run_path(@payroll_run), alert: "Only a Payroll Manager can approve payroll."
    end

    begin
      @payroll_run.approve!(current_user)
      redirect_back fallback_location: payroll_run_path(@payroll_run),
                    notice: "Payroll approved and locked. Exports are now unlocked."
    rescue ArgumentError => e
      redirect_back fallback_location: payroll_run_path(@payroll_run), alert: e.message
    end
  end

  def reject
    unless current_user.can_approve_payroll?
      return redirect_to payroll_run_path(@payroll_run), alert: "Only a Payroll Manager can reject payroll."
    end

    begin
      @payroll_run.reject!(current_user, params[:reason].presence || "Rejected by manager")
    Notifications.dispatch(:payroll_rejected, payroll_run: @payroll_run, actor: current_user, reason: params[:reason])
      redirect_back fallback_location: payroll_run_path(@payroll_run),
                    alert: "Payroll rejected and returned for correction."
    rescue ArgumentError => e
      redirect_back fallback_location: payroll_run_path(@payroll_run), alert: e.message
    end
  end

  def lock
    unless current_user.can_approve_payroll?
      return redirect_to payroll_run_path(@payroll_run), alert: "Only a Payroll Manager can lock payroll."
    end

    @payroll_run.lock!
    redirect_to payroll_run_path(@payroll_run), notice: "Payroll run locked."
  end

  def export_zra
    csv_data = Payroll::ExportZraPaye.call(@payroll_run, @tenant)
    send_data csv_data,
              filename: "ZRA_PAYE_#{@payroll_run.period_year}_#{@payroll_run.period_month.to_s.rjust(2, '0')}.csv",
              type: "text/csv"
  end

  def export_napsa
    csv_data = Payroll::ExportNapsa.call(@payroll_run, @tenant)
    send_data csv_data,
              filename: "NAPSA_#{@payroll_run.period_year}_#{@payroll_run.period_month.to_s.rjust(2, '0')}.csv",
              type: "text/csv"
  end

  def export_nhima
    csv_data = Payroll::ExportNhima.call(@payroll_run, @tenant)
    send_data csv_data,
              filename: "NHIMA_#{@payroll_run.period_year}_#{@payroll_run.period_month.to_s.rjust(2, '0')}.csv",
              type: "text/csv"
  end

  def export_bank
    csv_data = Payroll::ExportBankDisbursement.call(@payroll_run, @tenant)
    send_data csv_data,
              filename: "BANK_DISBURSEMENT_#{@payroll_run.period_year}_#{@payroll_run.period_month.to_s.rjust(2, '0')}.csv",
              type: "text/csv"
  end

  def export_bank_for
    bank_key = params[:bank].to_s
    groups = Payroll::GroupPayslipsByBank.call(@payroll_run)
    payslips = groups[bank_key]

    if payslips.blank?
      return redirect_to payroll_run_path(@payroll_run), alert: "No employees found for bank '#{bank_key}'."
    end

    batch = Payroll::DisbursementBatchBuilder.call(
      payroll_run: @payroll_run, bank_key: bank_key, tenant: @tenant
    )

    if batch.uploaded_at.present? || batch.status != "generated"
      return redirect_to disbursement_batch_path(batch),
                         alert: "Batch already uploaded/paid — re-download is disabled. Open the batch to reconcile."
    end

    formatter = Payroll::BankFormatters.for(bank_key)
    csv_data = formatter.call(payslips, @tenant)

    batch.update_columns(file_sha256: Digest::SHA256.hexdigest(csv_data), generated_at: Time.current)

    send_data csv_data, filename: batch.filename, type: "text/csv"
  end

  def export_sage
    csv_data = Payroll::ExportSageJournal.call(@payroll_run, @tenant)
    send_data csv_data,
              filename: "SAGE_JOURNAL_#{@payroll_run.period_year}_#{@payroll_run.period_month.to_s.rjust(2, '0')}.csv",
              type: "text/csv"
  end

  private

  def require_approved_for_export!
    return if @payroll_run.exportable?

    redirect_to payroll_run_path(@payroll_run),
                alert: "Exports are locked. This payroll run must be approved and locked by a Payroll Manager first."
  end

  def set_tenant
    current_subdomain = Apartment::Tenant.current
    @tenant = Tenant.find_by(subdomain: current_subdomain) || Tenant.first
    render plain: "No tenant configured.", status: :not_found unless @tenant
  end

  def set_payroll_run
    @payroll_run = PayrollRun.find(params[:id])
  end

  def payroll_run_params
    params.require(:payroll_run).permit(:period_year, :period_month, :cutoff_date, :payment_date)
  end
end
