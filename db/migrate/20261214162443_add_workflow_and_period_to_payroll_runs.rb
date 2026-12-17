class AddWorkflowAndPeriodToPayrollRuns < ActiveRecord::Migration[8.1]
  def change
    add_column :payroll_runs, :cutoff_date, :date
    add_column :payroll_runs, :payment_date, :date

    add_column :payroll_runs, :submitted_by_id, :integer
    add_column :payroll_runs, :submitted_at, :datetime
    add_column :payroll_runs, :approved_by_id, :integer
    add_column :payroll_runs, :approved_at, :datetime
    add_column :payroll_runs, :rejected_by_id, :integer
    add_column :payroll_runs, :rejected_at, :datetime
    add_column :payroll_runs, :rejection_reason, :text
  end
end
