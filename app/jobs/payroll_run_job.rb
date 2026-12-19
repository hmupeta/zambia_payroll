class PayrollRunJob < ApplicationJob
  queue_as :payroll

  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  def perform(tenant_subdomain, payroll_run_id)
    tenant = Tenant.find_by(subdomain: tenant_subdomain)

    Apartment::Tenant.switch(tenant_subdomain) do
      run = PayrollRun.find_by(id: payroll_run_id)
      return log_skip(payroll_run_id, "not found") if run.nil?
      return log_skip(payroll_run_id, "locked")     if run.locked?
      return log_skip(payroll_run_id, "already awaiting/approved") if run.approved_or_locked? || run.awaiting_approval?

      run.update!(status: 'processing')

      # Attendance-based overtime overrides (employees with attendance hours this period)
      overtime_overrides = Attendance::ApplyOvertimeToRun.call(payroll_run: run, tenant: tenant)

      failed_employees = []
      as_of = period_end_date(run)

      Employee.ready_for_payroll.find_each do |employee|
        next if run.payslips.exists?(employee_id: employee.id)

        begin
          overtime_override = overtime_overrides[employee.id]

          result = Payroll::CalculateStatutoryDeductions.call(
            employee,
            as_of: as_of,
            overtime_override: overtime_override
          )
          Payslip.from_result!(payroll_run: run, employee: employee, result: result)
        rescue StandardError => e
          failed_employees << employee.id
          Rails.logger.error(
            "[PayrollRunJob] run=#{payroll_run_id} employee=#{employee.id} " \
            "tenant=#{tenant_subdomain} error=#{e.class}: #{e.message}"
          )
        end
      end

      run.recompute_wcfcb!(tenant)
      run.recompute_totals!

      next_status = failed_employees.empty? ? 'pending_approval' : 'failed'
      run.update!(status: next_status, processed_at: Time.current)
    end
  end

  private

  def period_end_date(run)
    Date.new(run.period_year, run.period_month, -1)
  end

  def log_skip(payroll_run_id, reason)
    Rails.logger.info("[PayrollRunJob] skipping run=#{payroll_run_id} reason=#{reason}")
  end
end
