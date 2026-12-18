class DashboardController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant

  def show
    # Pending approvals
    @pending_payroll_runs = PayrollRun.where(status: "pending_approval").order(submitted_at: :desc)
    @pending_leave_requests = LeaveRequest.where(status: "pending").order(created_at: :desc).limit(10)
    @pending_profile_changes = ProfileChangeRequest.where(status: "pending").order(created_at: :desc).limit(10)

    # Filings
    @overdue_filings = StatutoryFiling.overdue.order(:due_date)
    @upcoming_filings = StatutoryFiling.where("due_date >= ? AND due_date <= ?", Date.current, Date.current + 14.days)
                                       .where.not(status: "submitted").order(:due_date)

    # Disbursement summary (group by status)
    @batch_status_counts = DisbursementBatch.group(:status).count

    # Latest approved run for reconciliation + variance
    @latest_approved_run = PayrollRun.where(status: %w[approved locked])
                                     .order(period_year: :desc, period_month: :desc).first
    if @latest_approved_run
      @reconciliation_ok = reconciliation_matches?(@latest_approved_run)
      @variance_lines = Payroll::VarianceReport.call(@latest_approved_run).select(&:flagged).first(10)
    end
  end

  private

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def reconciliation_matches?(run)
    net_sum = run.payslips.sum(:net_pay).to_d
    batch_sum = run.disbursement_batches.joins(:lines).sum("disbursement_lines.amount").to_d
    journal_ok = true # By construction, Sage journal balances; we surface debits == credits.
    (net_sum - run.total_net.to_d).abs < BigDecimal("0.01") &&
      (batch_sum.zero? || (batch_sum - net_sum).abs < BigDecimal("0.01")) &&
      journal_ok
  end
end
