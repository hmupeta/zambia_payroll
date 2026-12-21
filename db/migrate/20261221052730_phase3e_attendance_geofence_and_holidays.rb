class Phase3eAttendanceGeofenceAndHolidays < ActiveRecord::Migration[8.1]
  def change
    add_column :tenants, :work_lat,          :decimal, precision: 10, scale: 6
    add_column :tenants, :work_lng,          :decimal, precision: 10, scale: 6
    add_column :tenants, :work_radius_m,     :integer, default: 200
    add_column :tenants, :enforce_geofence,  :boolean, null: false, default: false

    add_column :payroll_settings, :skip_public_holidays_for_leave, :boolean, null: false, default: true

    create_table :public_holidays do |t|
      t.string :country_code, null: false, default: "ZM"
      t.date   :holiday_date, null: false
      t.string :name,         null: false
      t.timestamps
    end
    add_index :public_holidays, [:country_code, :holiday_date], unique: true, name: "idx_holidays_country_date"
  end
end
