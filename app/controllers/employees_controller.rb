require "csv"

class EmployeesController < ApplicationController
  before_action :require_login!
  before_action :set_tenant
  before_action :set_employee, only: [:show, :edit, :update, :destroy, :reactivate]

  SORT_OPTIONS = {
    "name_asc"    => "Name (A → Z)",
    "name_desc"   => "Name (Z → A)",
    "salary_desc" => "Basic Salary (High → Low)",
    "salary_asc"  => "Basic Salary (Low → High)",
    "hire_desc"   => "Hire Date (Newest)",
    "hire_asc"    => "Hire Date (Oldest)",
    "status_asc"  => "Status"
  }.freeze

  def index
    @sort = SORT_OPTIONS.key?(params[:sort]) ? params[:sort] : "name_asc"
    @q = params[:q].to_s.strip
    @status_filter = params[:status].to_s.strip
    @ready_filter = params[:ready].to_s.strip
    @bank_filter = params[:bank].to_s.strip

    scope = Employee.all

    if @q.present?
      pattern = "%#{@q.downcase}%"
      scope = scope.where(
        "LOWER(first_name) LIKE :p OR LOWER(last_name) LIKE :p OR LOWER(nrc) LIKE :p OR LOWER(COALESCE(tpin,'')) LIKE :p OR LOWER(COALESCE(napsa_number,'')) LIKE :p OR LOWER(COALESCE(nhima_number,'')) LIKE :p OR LOWER(COALESCE(bank_name,'')) LIKE :p OR LOWER(COALESCE(bank_account_number,'')) LIKE :p",
        p: pattern
      )
    end

    scope = scope.where(status: @status_filter) if Employee::STATUSES.include?(@status_filter)

    if @ready_filter == "yes"
      scope = scope.where.not(tpin: nil).where.not(napsa_number: nil).where.not(nhima_number: nil).where.not(date_of_birth: nil)
    elsif @ready_filter == "no"
      scope = scope.where("tpin IS NULL OR napsa_number IS NULL OR nhima_number IS NULL OR date_of_birth IS NULL")
    end

    scope = apply_sort(scope, @sort)

    @employees = scope.to_a

    if @bank_filter.present?
      @employees = @employees.select { |e| normalize_bank_key(e.bank_name) == @bank_filter }
    end

    @total_count = Employee.count
    @ready_count = Employee.ready_for_payroll.count
    @filtered_count = @employees.size

    # Distinct bank keys currently represented in employees table
    @bank_filter_options = Employee.pluck(:bank_name).compact.uniq.map { |b| normalize_bank_key(b) }.uniq.sort
  end

  def export
    # Reuse index filtering logic without rendering
    @sort = SORT_OPTIONS.key?(params[:sort]) ? params[:sort] : "name_asc"
    @q = params[:q].to_s.strip
    @status_filter = params[:status].to_s.strip
    @ready_filter = params[:ready].to_s.strip
    @bank_filter = params[:bank].to_s.strip

    scope = Employee.all
    if @q.present?
      pattern = "%#{@q.downcase}%"
      scope = scope.where(
        "LOWER(first_name) LIKE :p OR LOWER(last_name) LIKE :p OR LOWER(nrc) LIKE :p OR LOWER(COALESCE(tpin,'')) LIKE :p OR LOWER(COALESCE(napsa_number,'')) LIKE :p OR LOWER(COALESCE(nhima_number,'')) LIKE :p OR LOWER(COALESCE(bank_name,'')) LIKE :p",
        p: pattern
      )
    end
    scope = scope.where(status: @status_filter) if Employee::STATUSES.include?(@status_filter)
    if @ready_filter == "yes"
      scope = scope.where.not(tpin: nil).where.not(napsa_number: nil).where.not(nhima_number: nil).where.not(date_of_birth: nil)
    elsif @ready_filter == "no"
      scope = scope.where("tpin IS NULL OR napsa_number IS NULL OR nhima_number IS NULL OR date_of_birth IS NULL")
    end
    scope = apply_sort(scope, @sort)

    rows = scope.to_a
    rows = rows.select { |e| normalize_bank_key(e.bank_name) == @bank_filter } if @bank_filter.present?

    csv_data = CSV.generate(headers: true) do |csv|
      csv << [
        "full_name", "first_name", "last_name", "nrc", "tpin", "napsa_number", "nhima_number",
        "date_of_birth", "gender", "nationality", "marital_status",
        "job_title", "nature_of_employment", "status", "hire_date", "termination_date",
        "basic_salary", "housing_allowance", "transport_allowance", "other_allowances", "overtime", "bonus", "gross_pay",
        "bank_name", "bank_branch", "bank_account_number",
        "next_of_kin_name", "next_of_kin_relationship", "next_of_kin_phone", "dependants_count",
        "portal_email", "portal_active", "payroll_ready"
      ]
      rows.each do |e|
        csv << [
          e.full_name, e.first_name, e.last_name, e.nrc, e.tpin, e.napsa_number, e.nhima_number,
          e.date_of_birth&.strftime("%Y-%m-%d"), e.gender, e.nationality, e.marital_status,
          e.job_title, e.nature_of_employment, e.status, e.hire_date&.strftime("%Y-%m-%d"), e.termination_date&.strftime("%Y-%m-%d"),
          e.basic_salary.to_f.round(2), e.housing_allowance.to_f.round(2), e.transport_allowance.to_f.round(2),
          e.other_allowances.to_f.round(2), e.overtime.to_f.round(2), e.bonus.to_f.round(2), e.gross_pay.to_f.round(2),
          e.bank_name, e.bank_branch, e.bank_account_number,
          e.next_of_kin_name, e.next_of_kin_relationship, e.next_of_kin_phone, e.dependants_count,
          e.email_address, e.portal_active? ? "Yes" : "No",
          (e.tpin.present? && e.napsa_number.present? && e.nhima_number.present? && e.date_of_birth.present?) ? "Yes" : "No"
        ]
      end
    end

    send_data csv_data,
              filename: "employees_#{Date.current.strftime('%Y%m%d')}.csv",
              type: "text/csv"
  end

  def import_template
    csv_data = CSV.generate(headers: true) do |csv|
      csv << %w[
        first_name last_name initials nrc tpin napsa_number nhima_number
        date_of_birth gender nationality marital_status
        job_title nature_of_employment status hire_date
        basic_salary housing_allowance transport_allowance other_allowances overtime bonus
        bank_name bank_branch bank_account_number
        residential_address postal_address
        next_of_kin_name next_of_kin_relationship next_of_kin_phone dependants_count disabled
      ]
      csv << [
        "Chanda", "Mwape", "C.M.", "123456/78/9", "1000000010", "NAPSA-100", "NHIMA-100",
        "1990-05-15", "Male", "Zambian", "Married",
        "Teacher", "permanent", "active", "2024-01-15",
        "10000.00", "2500.00", "500.00", "0.00", "0.00", "0.00",
        "First National Bank (FNB)", "Lusaka", "0123456789",
        "Plot 10, Lusaka", "P.O. Box 100, Lusaka",
        "Jane Mwape", "spouse", "0977123456", "2", "no"
      ]
    end

    send_data csv_data,
              filename: "employees_import_template.csv",
              type: "text/csv"
  end

  def import
    if request.post?
      file = params[:file]
      if file.blank?
        @import_result = Hr::ImportEmployeesCsv::Result.new(created_count: 0, skipped_count: 0, errors: ["Please choose a CSV file to upload."])
      else
        @import_result = Hr::ImportEmployeesCsv.call(file)
      end
    end
  end

  def show
    @settlement      = Hr::CalculateLeaveAndSeverance.call(@employee)
    @balance         = Hr::LeaveBalance.call(@employee)
    @dependants      = @employee.dependants.order(:relationship, :full_name)
    @payslips        = @employee.payslips.includes(:payroll_run).order(created_at: :desc).limit(5)
    @change_requests = @employee.profile_change_requests.order(created_at: :desc).limit(5)
    @line_manager    = @employee.line_manager
  end

  def new
    @employee = Employee.new(
      status: "active",
      nature_of_employment: "permanent",
      hire_date: Date.current,
      basic_salary: 0,
      housing_allowance: 0,
      transport_allowance: 0,
      other_allowances: 0,
      overtime: 0,
      bonus: 0,
      dependants_count: 0
    )
  end

  def create
    @employee = Employee.new(employee_params)
    if @employee.save
      redirect_to employees_path, notice: "Employee onboarded successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @employee.update(employee_params)
      redirect_to employee_path(@employee), notice: "Employee updated successfully."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @employee.update!(status: "terminated", termination_date: Date.current)
    redirect_to employees_path, notice: "#{@employee.full_name} marked as terminated."
  end

  def reactivate
    @employee.update!(status: "active", termination_date: nil)
    redirect_to employees_path, notice: "#{@employee.full_name} reactivated."
  end

  private

  def apply_sort(scope, sort)
    case sort
    when "name_desc"
      scope.order(Arel.sql("LOWER(last_name) DESC, LOWER(first_name) DESC"))
    when "salary_desc"
      scope.order(basic_salary: :desc)
    when "salary_asc"
      scope.order(basic_salary: :asc)
    when "hire_desc"
      scope.order(hire_date: :desc)
    when "hire_asc"
      scope.order(hire_date: :asc)
    when "status_asc"
      scope.order(status: :asc, last_name: :asc)
    else
      scope.order(Arel.sql("LOWER(last_name) ASC, LOWER(first_name) ASC"))
    end
  end

  def normalize_bank_key(bank_name)
    return "unassigned" if bank_name.blank?
    if defined?(Payroll::GroupPayslipsByBank)
      Payroll::GroupPayslipsByBank.normalize_bank(bank_name)
    else
      bank_name.to_s.downcase.parameterize
    end
  end

  def set_tenant
    current_subdomain = Apartment::Tenant.current
    @tenant = Tenant.find_by(subdomain: current_subdomain) || Tenant.first
  end

  def set_employee
    @employee = Employee.find(params[:id])
  end

  def employee_params
    params.require(:employee).permit(
      :first_name, :last_name, :initials, :nrc, :tpin, :napsa_number, :nhima_number,
      :date_of_birth, :gender, :nationality, :marital_status,
      :residential_address, :postal_address, :passport_number, :passport_country,
      :pension_number, :previous_employment_details,
      :job_title, :nature_of_employment, :place_of_engagement, :working_hours,
      :basic_salary, :housing_allowance, :transport_allowance, :other_allowances,
      :overtime, :bonus, :disabled, :status, :hire_date, :termination_date,
      :bank_name, :bank_branch, :bank_account_number, :payment_method, :mobile_money_provider, :mobile_money_number,
      :next_of_kin_name, :next_of_kin_relationship, :next_of_kin_phone, :dependants_count,
      :email_address, :password, :password_confirmation, :portal_active,
      :user_id, :line_manager_id
    )
  end
end
