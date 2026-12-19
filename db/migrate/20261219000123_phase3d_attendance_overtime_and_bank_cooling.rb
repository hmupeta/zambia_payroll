class Phase3dAttendanceOvertimeAndBankCooling < ActiveRecord::Migration[8.1]
  def change
    create_table :attendance_entries do |t|
      t.references :employee, null: false, foreign_key: true
      t.date     :work_date,     null: false
      t.datetime :clock_in_at,   null: false
      t.datetime :clock_out_at
      t.decimal  :clock_in_lat,  precision: 10, scale: 6
      t.decimal  :clock_in_lng,  precision: 10, scale: 6
      t.decimal  :clock_out_lat, precision: 10, scale: 6
      t.decimal  :clock_out_lng, precision: 10, scale: 6
      t.decimal  :hours_worked,   precision: 6, scale: 2, default: "0.0"
      t.decimal  :overtime_hours, precision: 6, scale: 2, default: "0.0"
      t.string   :status, null: false, default: "clocked_in"
      t.string   :note
      t.timestamps
    end
    add_index :attendance_entries, [:employee_id, :work_date], unique: true, name: "idx_attendance_emp_date"
    add_index :attendance_entries, :work_date
    add_index :attendance_entries, :status

    add_column :payroll_settings, :standard_working_hours_per_day, :decimal, precision: 5, scale: 2, default: "8.0", null: false
    add_column :payroll_settings, :working_days_per_month,         :integer, default: 22, null: false
    add_column :payroll_settings, :overtime_multiplier,            :decimal, precision: 5, scale: 2, default: "1.5", null: false
    add_column :payroll_settings, :auto_attendance_overtime,       :boolean, default: true, null: false
    add_column :payroll_settings, :bank_change_cooling_days,       :integer, default: 7, null: false

    add_column :payslips, :overtime, :decimal, precision: 12, scale: 2, default: "0.0", null: false
    add_column :profile_change_requests, :effective_at, :datetime
    add_column :profile_change_requests, :applied_at,   :datetime
  end
end
