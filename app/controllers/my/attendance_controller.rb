module My
  class AttendanceController < BaseController
    def show
      today = Date.current
      @today_entry = current_employee.attendance_entries.find_by(work_date: today)
      @open_entry  = current_employee.attendance_entries.open_entries.order(clock_in_at: :desc).first

      @entries = current_employee.attendance_entries
        .where(work_date: (Date.current - 30.days)..Date.current)
        .order(work_date: :desc)

      @settings = PayrollSetting.current
    end

    def clock_in
      result = Attendance::ClockIn.call(employee: current_employee, lat: params[:lat], lng: params[:lng], tenant: @tenant)
      if result.success
        redirect_to my_attendance_path, notice: "Clocked in at #{result.entry.clock_in_at.strftime('%H:%M')}."
      else
        redirect_to my_attendance_path, alert: result.error
      end
    end

    def clock_out
      result = Attendance::ClockOut.call(employee: current_employee, lat: params[:lat], lng: params[:lng])
      if result.success
        redirect_to my_attendance_path, notice: "Clocked out at #{result.entry.clock_out_at.strftime('%H:%M')} — #{result.entry.hours_worked}h worked."
      else
        redirect_to my_attendance_path, alert: result.error
      end
    end
  end
end
