module My
  class PayslipsController < BaseController
    before_action :set_payslip, only: [:show, :download_pdf]

    def index
      @payslips = visible_payslips.order(created_at: :desc)
    end

    def show
    end

    def download_pdf
      pdf_data = Payroll::GeneratePayslipPdf.call(@payslip, @tenant)
      send_data pdf_data,
                filename: "Payslip_#{@payslip.employee_name.parameterize}_#{@payslip.payroll_run.period_year}_#{@payslip.payroll_run.period_month.to_s.rjust(2, '0')}.pdf",
                type: "application/pdf",
                disposition: "inline"
    end

    private

    def visible_payslips
      current_employee.payslips.joins(:payroll_run)
        .where(payroll_runs: { status: %w[approved locked completed] })
    end

    def set_payslip
      @payslip = visible_payslips.find(params[:id])
    end
  end
end
