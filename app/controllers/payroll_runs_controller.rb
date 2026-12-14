class PayrollRunsController < ApplicationController
  before_action :require_login!
  before_action :set_tenant
  before_action :set_payroll_run, only: [:show, :export_zra, :export_napsa, :export_nhima, :export_bank, :lock]

  def index
    @payroll_runs = PayrollRun.order(period_year: :desc, period_month: :desc)
    @employees_count = Employee.ready_for_payroll.count
  end

  def create
    @payroll_run = PayrollRun.new(payroll_run_params.merge(status: "draft"))

    if @payroll_run.save
      # Run synchronously in development for immediate UI feedback;
      # enqueue in background for production/staging.
      if Rails.env.development?
        PayrollRunJob.perform_now(@tenant.subdomain, @payroll_run.id)
        redirect_to payroll_run_path(@payroll_run), notice: "Payroll run processed."
      else
        PayrollRunJob.perform_later(@tenant.subdomain, @payroll_run.id)
        redirect_to payroll_run_path(@payroll_run), notice: "Payroll run started. Refresh in a moment to see payslips."
      end
    else
      redirect_to payroll_runs_path, alert: @payroll_run.errors.full_messages.to_sentence
    end
  end

  def show
    @payslips = @payroll_run.payslips.order(:employee_name)
  end

  def lock
    if @payroll_run.payslips.any?
      @payroll_run.lock!
      redirect_to payroll_run_path(@payroll_run), notice: "Payroll run locked. Payslips are now read-only."
    else
      redirect_to payroll_run_path(@payroll_run), alert: "Cannot lock an empty payroll run."
    end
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

  private

  def set_tenant
    current_subdomain = Apartment::Tenant.current
    @tenant = Tenant.find_by(subdomain: current_subdomain) || Tenant.first
    unless @tenant
      render plain: "No tenant configured.", status: :not_found
    end
  end

  def set_payroll_run
    @payroll_run = PayrollRun.find(params[:id])
  end

  def payroll_run_params
    params.require(:payroll_run).permit(:period_year, :period_month)
  end
end