class PayslipsController < ApplicationController
  before_action :require_login!
  before_action :set_tenant

  def download_pdf
    payslip = Payslip.find(params[:id])
    pdf_data = Payroll::GeneratePayslipPdf.call(payslip, @tenant)

    send_data pdf_data,
              filename: "Payslip_#{payslip.employee_name.parameterize}_#{payslip.payroll_run.period_year}_#{payslip.payroll_run.period_month.to_s.rjust(2, '0')}.pdf",
              type: "application/pdf",
              disposition: "inline"
  end
end