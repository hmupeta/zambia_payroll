module My
  module Api
    class AttendanceController < BaseController
      def index
        entries = current_employee.attendance_entries
          .where(work_date: (Date.current - 30.days)..Date.current)
          .order(work_date: :desc)
        render_ok(entries.map { |e| serialize(e) })
      end

      def clock_in
        result = Attendance::ClockIn.call(
          employee: current_employee,
          lat: params[:lat],
          lng: params[:lng],
          tenant: current_tenant_for_api
        )
        if result.success
          render_ok(serialize(result.entry), status: :created)
        else
          render_error(result.error)
        end
      end

      def clock_out
        result = Attendance::ClockOut.call(
          employee: current_employee,
          lat: params[:lat],
          lng: params[:lng]
        )
        if result.success
          render_ok(serialize(result.entry))
        else
          render_error(result.error)
        end
      end

      private

      def serialize(e)
        {
          id: e.id,
          work_date: e.work_date.to_s,
          clock_in_at: e.clock_in_at&.iso8601,
          clock_out_at: e.clock_out_at&.iso8601,
          hours_worked: e.hours_worked.to_s,
          overtime_hours: e.overtime_hours.to_s,
          status: e.status
        }
      end
    end
  end
end
