require "csv"

class AttendanceReportsController < ApplicationController
  before_action :require_tenant_login!
  before_action :authorize_hr!
  before_action :set_tenant

  def index
    @year  = (params[:year].presence  || Date.current.year).to_i
    @month = (params[:month].presence || Date.current.month).to_i

    period_range = Date.new(@year, @month, 1)..Date.new(@year, @month, -1)
    @entries = AttendanceEntry.where(work_date: period_range).includes(:employee).order(work_date: :desc)

    @by_employee = @entries.group_by(&:employee_id).transform_values do |list|
      {
        employee: list.first.employee,
        days: list.size,
        total_hours: list.sum(&:hours_worked).to_d,
        overtime_hours: list.sum(&:overtime_hours).to_d,
        missing_out: list.count { |e| e.status == "missing_out" }
      }
    end
  end

  def export
    year  = (params[:year].presence  || Date.current.year).to_i
    month = (params[:month].presence || Date.current.month).to_i

    period_range = Date.new(year, month, 1)..Date.new(year, month, -1)
    entries = AttendanceEntry.where(work_date: period_range).includes(:employee).order(:work_date)

    csv_data = CSV.generate(headers: true) do |csv|
      csv << [
        "work_date", "employee_name", "employee_nrc",
        "clock_in_at", "clock_out_at",
        "hours_worked", "overtime_hours", "status", "note"
      ]
      entries.each do |e|
        csv << [
          e.work_date.to_s,
          e.employee.full_name,
          e.employee.nrc,
          e.clock_in_at&.iso8601,
          e.clock_out_at&.iso8601,
          e.hours_worked.to_s,
          e.overtime_hours.to_s,
          e.status,
          e.note.to_s
        ]
      end
    end

    send_data csv_data,
              filename: "attendance_#{year}_#{month.to_s.rjust(2, '0')}_#{@tenant.subdomain}.csv",
              type: "text/csv"
  end

  private

  def authorize_hr!
    unless current_user.can_manage_employees?
      redirect_to payroll_runs_path, alert: "Attendance reports are available to HR and Payroll staff."
    end
  end

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end
end
