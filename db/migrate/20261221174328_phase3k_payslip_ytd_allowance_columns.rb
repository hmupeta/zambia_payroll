class Phase3kPayslipYtdAllowanceColumns < ActiveRecord::Migration[8.1]
  def change
    add_column :payslips, :housing_allowance,   :decimal, precision: 12, scale: 2, default: "0.0", null: false
    add_column :payslips, :transport_allowance, :decimal, precision: 12, scale: 2, default: "0.0", null: false
    add_column :payslips, :other_allowances,    :decimal, precision: 12, scale: 2, default: "0.0", null: false
    add_column :payslips, :bonus,               :decimal, precision: 12, scale: 2, default: "0.0", null: false
  end
end
