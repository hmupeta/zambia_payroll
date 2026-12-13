class PayrollRunJob < ApplicationJob
  queue_as :payroll

  # Retries are safe because the job is idempotent: existing payslips are skipped.
  retry_on StandardError, wait: :polynomially_longer, attempts: 3

  def perform(tenant_subdomain, payroll_run_id)
    Apartment::Tenant.switch(tenant_subdomain) do
      run = PayrollRun.find_by(id: payroll_run_id)
      return log_skip(payroll_run_id, "not found") if run.nil?
      return log_skip(payroll_run_id, "locked")     if run.locked?
      return log_skip(payroll_run_id, "completed")  if run.status == 'completed'

      run.update!(status: 'processing')

      failed_employees = []
      as_of = period_end_date(run)

      Employee.ready_for_payroll.find_each do |employee|
        next if run.payslips.exists?(employee_id: employee.id)

        begin
          result = Payroll::CalculateStatutoryDeductions.call(employee, as_of: as_of)
          Payslip.from_result!(payroll_run: run, employee: employee, result: result)
        rescue StandardError => e
          failed_employees << employee.id
          Rails.logger.error(
            "[PayrollRunJob] run=#{payroll_run_id} employee=#{employee.id} " \
            "tenant=#{tenant_subdomain} error=#{e.class}: #{e.message}"
          )
        end
      end

      run.recompute_totals!
      run.update!(
        status: failed_employees.empty? ? 'completed' : 'failed',
        processed_at: Time.current
      )

      Rails.logger.info(
        "[PayrollRunJob] run=#{payroll_run_id} tenant=#{tenant_subdomain} " \
        "payslips=#{run.payslips.count} failed=#{failed_employees.size}"
      )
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