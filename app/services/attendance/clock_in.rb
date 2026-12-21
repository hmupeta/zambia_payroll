module Attendance
  class ClockIn
    Result = Data.define(:success, :entry, :error)

    def self.call(employee:, lat: nil, lng: nil, note: nil, work_date: Date.current, now: Time.current, tenant: nil)
      new(employee: employee, lat: lat, lng: lng, note: note, work_date: work_date, now: now, tenant: tenant).call
    end

    def initialize(employee:, lat:, lng:, note:, work_date:, now:, tenant:)
      @employee = employee
      @lat = lat
      @lng = lng
      @note = note
      @work_date = work_date
      @now = now
      @tenant = tenant
    end

    def call
      # Geofence enforcement (only when tenant has enable_geofence + coords set)
      if @tenant.present?
        geo = Attendance::Geofence.check(tenant: @tenant, lat: @lat, lng: @lng)
        if geo[:enabled] && !geo[:within]
          return Result.new(success: false, entry: nil, error: "Clock-in rejected: #{geo[:reason]}")
        end
      end

      existing = @employee.attendance_entries.find_by(work_date: @work_date)
      if existing.present?
        return Result.new(success: false, entry: existing, error: "Already clocked in for #{@work_date}")
      end

      entry = @employee.attendance_entries.create!(
        work_date: @work_date,
        clock_in_at: @now,
        clock_in_lat: @lat,
        clock_in_lng: @lng,
        status: "clocked_in",
        note: @note
      )
      Result.new(success: true, entry: entry, error: nil)
    rescue ActiveRecord::RecordInvalid => e
      Result.new(success: false, entry: nil, error: e.message)
    end
  end
end
