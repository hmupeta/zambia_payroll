module My
  module Api
    class PayslipsController < BaseController
      def index
        payslips = current_employee.payslips.joins(:payroll_run)
          .where(payroll_runs: { status: %w[approved locked] })
          .includes(:payroll_run)
          .order("payroll_runs.period_year DESC, payroll_runs.period_month DESC")

        render_ok(payslips.map { |ps| serialize_payslip(ps) })
      end

      def show
        ps = current_employee.payslips.joins(:payroll_run)
          .where(payroll_runs: { status: %w[approved locked] })
          .find(params[:id])

        render_ok(serialize_payslip(ps))
      rescue ActiveRecord::RecordNotFound
        render_error("not found", status: :not_found)
      end

      private

      def serialize_payslip(ps)
        {
          id: ps.id,
          period: "#{ps.payroll_run.period_year}/#{ps.payroll_run.period_month.to_s.rjust(2, '0')}",
          gross_pay: ps.gross_pay.to_s,
          basic_salary: ps.basic_salary.to_s,
          napsa_employee: ps.napsa_employee.to_s,
          paye: ps.paye.to_s,
          nhima_employee: ps.nhima_employee.to_s,
          net_pay: ps.net_pay.to_s,
          pdf_url: "#{request.base_url}/my/payslips/#{ps.id}/download_pdf"
        }
      end
    end
  end
end
