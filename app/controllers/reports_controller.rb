require "csv"

class ReportsController < ApplicationController
  before_action :require_tenant_login!
  before_action :set_tenant

  def index
    @years = (PayrollRun.distinct.pluck(:period_year).sort.reverse.presence || [Date.current.year])
  end

  def p16
    year = params[:year].to_i
    year = Date.current.year if year <= 0
    csv_data = Payroll::ExportZraP16.call(@tenant, year)
    send_data csv_data, filename: "P16_#{@tenant.subdomain}_#{year}.csv", type: "text/csv"
  end

  def wcfcb
    year = params[:year].to_i
    year = Date.current.year if year <= 0
    csv_data = Payroll::ExportWcfcb.call(@tenant, year)
    send_data csv_data, filename: "WCFCB_#{@tenant.subdomain}_#{year}.csv", type: "text/csv"
  end

  private

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end
end
