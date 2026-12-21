module Whatsapp
  class CommandRouter
    def self.call(employee:, session:, body:, tenant:)
      cmd = body.to_s.strip.downcase.gsub(/\s+/, " ")

      case cmd
      when "help", "?", "menu"
        help_text(tenant, employee)
      when "payslip", "payslips", "last payslip", "payslip pdf"
        payslip_summary(employee, tenant)
      when "balance", "leave balance"
        leave_balance(employee)
      when "leave"
        leave_balance(employee) + "\n\nSend APPLY LEAVE to start a new request."
      when "status"
        status_summary(employee, tenant)
      when "apply leave", "leave apply", "new leave", "request leave"
        Whatsapp::Flows::LeaveApplication.start(employee: employee, session: session, tenant: tenant)
      when ""
        "Send HELP to see available commands."
      else
        "Sorry, I didn't understand '#{body.to_s.truncate(30)}'. Send HELP to see available commands."
      end
    end

    def self.help_text(tenant, employee)
      "Hi #{employee.first_name}! #{tenant.name} Payroll Bot commands:\n" \
        "• PAYSLIP — latest payslip summary\n" \
        "• BALANCE — annual leave balance\n" \
        "• APPLY LEAVE — submit a leave request\n" \
        "• STATUS — pending leave requests\n" \
        "• HELP — this menu"
    end

    def self.payslip_summary(employee, tenant)
      latest = employee.payslips.joins(:payroll_run)
        .where(payroll_runs: { status: %w[approved locked] })
        .order("payroll_runs.period_year DESC, payroll_runs.period_month DESC")
        .first

      return "No approved payslips yet. You'll be notified when payroll is approved." if latest.nil?

      period = "#{latest.payroll_run.period_year}/#{latest.payroll_run.period_month.to_s.rjust(2, '0')}"
      "Your latest payslip (#{period}):\n" \
        "Gross:    ZMW #{format_money(latest.gross_pay)}\n" \
        "NAPSA:    ZMW #{format_money(latest.napsa_employee)}\n" \
        "PAYE:     ZMW #{format_money(latest.paye)}\n" \
        "NHIMA:    ZMW #{format_money(latest.nhima_employee)}\n" \
        "Net pay:  ZMW #{format_money(latest.net_pay)}\n\n" \
        "View PDF: #{TenantUrl.for(tenant, "/my/payslips/#{latest.id}")}"
    end

    def self.leave_balance(employee)
      bal = Hr::LeaveBalance.call(employee)
      "Annual leave balance:\n" \
        "Accrued:   #{bal.accrued} days\n" \
        "Taken:     #{bal.taken} days\n" \
        "Pending:   #{bal.pending} days\n" \
        "Available: #{bal.available} days"
    end

    def self.status_summary(employee, tenant)
      pending = employee.leave_requests.where(status: "pending").count
      msg = "Pending leave requests: #{pending}"
      msg += "\nView: #{TenantUrl.for(tenant, "/my/leave_requests")}" if pending > 0
      msg
    end

    def self.format_money(v)
      whole, frac = format("%.2f", v.to_d).split(".")
      "#{whole.reverse.scan(/\d{1,3}/).join(',').reverse}.#{frac}"
    end
  end
end
