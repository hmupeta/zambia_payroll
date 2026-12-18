class DocumentsController < ApplicationController
  before_action :require_login!
  before_action :set_tenant
  before_action :set_employee

  def index
    @templates = Hr::EmploymentCodeDocument::TEMPLATES
  end

  def generate
    template = params[:template].to_s
    pdf_data = Hr::EmploymentCodeDocument.call(@employee, @tenant, template)

    send_data pdf_data,
              filename: "#{template}_#{@employee.full_name.parameterize}_#{Date.current.strftime('%Y%m%d')}.pdf",
              type: "application/pdf",
              disposition: "inline"
  rescue StandardError => e
    redirect_to employee_documents_path(@employee), alert: "Could not generate document: #{e.message}"
  end

  private

  def set_tenant
    @tenant = Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
  end

  def set_employee
    @employee = Employee.find(params[:employee_id])
  end
end
