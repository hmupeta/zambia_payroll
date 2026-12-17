module My
  class DashboardController < BaseController
    def show
      @balance = Hr::LeaveBalance.call(current_employee)
      visible = current_employee.payslips.joins(:payroll_run)
        .where(payroll_runs: { status: %w[approved locked completed] })
        .order(created_at: :desc)
      @recent_payslips = visible.limit(3)
      @pending_leave = current_employee.leave_requests.where(status: "pending").order(created_at: :desc)
    end
  end
end
