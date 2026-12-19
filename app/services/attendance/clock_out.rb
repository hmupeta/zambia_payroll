module Attendance
  class ClockOut
    Result = Data.define(:success, :entry, :error)

    def self.call(employee:, lat: nil, lng: nil, now: Time.current)
      new(employee: employee, lat: lat, lng: lng, now: now).call
    end

    def initialize(employee:, lat:, lng:, now:)
      @employee = employee
      @lat = lat
      @lng = lng
      @now = now
    end

    def call
      entry = @employee.attendance_entries.open_entries.order(clock_in_at: :desc).first
      if entry.nil?
        return Result.new(success: false, entry: nil, error: "No open clock-in found")
      end

      settings = PayrollSetting.current
      standard_hours = settings.standard_working_hours_per_day.to_d

      hours = ((@now - entry.clock_in_at) / 3600.0).to_d.round(2)
      overtime = [hours - standard_hours, 0.to_d].max.round(2)

      entry.update!(
        clock_out_at: @now,
        clock_out_lat: @lat,
        clock_out_lng: @lng,
        hours_worked: hours,
        overtime_hours: overtime,
        status: "complete"
      )
      Result.new(success: true, entry: entry, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      Result.new(success: false, entry: entry, error: e.message)
    end
  end
end
