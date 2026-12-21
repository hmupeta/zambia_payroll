class ConsolidatedReportsController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_group!
  before_action :set_tenant

  def show
    @year = (params[:year].presence || Date.current.year).to_i
    @subsidiaries = @tenant.subsidiaries.to_a

    if @subsidiaries.empty?
      return redirect_to dashboard_path, alert: "This tenant has no subsidiaries configured."
    end

    @rows = @subsidiaries.map do |sub|
      Apartment::Tenant.switch(sub.subdomain) do
        {
          tenant:         sub,
          employee_count: Employee.count,
          ready_count:    Employee.ready_for_payroll.count,
          payroll_runs:   PayrollRun.where(period_year: @year, status: %w[approved locked]).count,
          gross_ytd:      PayrollRun.where(period_year: @year, status: %w[approved locked]).sum(:total_gross).to_d,
          net_ytd:        PayrollRun.where(period_year: @year, status: %w[approved locked]).sum(:total_net).to_d,
          paye_ytd:       PayrollRun.where(period_year: @year, status: %w[approved locked]).sum(:total_paye).to_d
        }
      end
    end

    @totals = {
      employee_count: @rows.sum { |r| r[:employee_count] },
      gross_ytd:      @rows.sum { |r| r[:gross_ytd] },
      net_ytd:        @rows.sum { |r| r[:net_ytd] },
      paye_ytd:       @rows.sum { |r| r[:paye_ytd] }
    }
  end

  private

  def authorize_group!
    unless current_user.can_approve_payroll?
      redirect_to dashboard_path, alert: "Group reports are available to Payroll Managers."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end
end
