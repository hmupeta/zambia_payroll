class StatutoryFilingsController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant

  def index
    @overdue   = StatutoryFiling.overdue.order(:due_date)
    @upcoming  = StatutoryFiling.where("due_date >= ?", Date.current).where.not(status: "submitted").order(:due_date)
    @submitted = StatutoryFiling.where(status: "submitted").order(submitted_at: :desc).limit(20)
    @years     = (PayrollRun.distinct.pluck(:period_year).sort.reverse.presence || [Date.current.year])
  end

  def mark_submitted
    filing = StatutoryFiling.find(params[:id])
    filing.update!(
      status: "submitted",
      submitted_at: Time.current,
      reference: params[:reference].presence,
      notes: params[:notes].presence
    )
    redirect_to statutory_filings_path, notice: "#{filing.label} marked as submitted."
  end

  def generate_wcfcb
    year = params[:year].to_i
    year = Date.current.year if year <= 0
    StatutoryFiling.ensure_wcfcb_annual!(year)
    redirect_to statutory_filings_path, notice: "WCFCB Annual Return filing created for #{year}."
  end

  private

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end
end
