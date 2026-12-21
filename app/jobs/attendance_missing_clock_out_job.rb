class AttendanceMissingClockOutJob < ApplicationJob
  queue_as :default

  # Marks stale clocked_in entries from previous days as missing_out.
  # Hours fall back to standard_working_hours_per_day; overtime = 0.
  def perform
    Tenant.active.find_each do |tenant|
      Apartment::Tenant.switch(tenant.subdomain) do
        stale = AttendanceEntry.where(status: "clocked_in").where("work_date < ?", Date.current)
        next if stale.empty?

        settings = PayrollSetting.current
        standard = settings.standard_working_hours_per_day.to_d

        stale.find_each do |entry|
          entry.update!(
            status: "missing_out",
            hours_worked: standard,
            overtime_hours: 0
          )
        end

        Rails.logger.info("[AttendanceMissingClockOutJob] tenant=#{tenant.subdomain} closed #{stale.count} stale entries")
      end
    end
  end
end
