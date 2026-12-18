module My
  class LeaveRequestsController < BaseController
    before_action :set_leave_request, only: [:show, :cancel]

    def index
      @leave_requests = current_employee.leave_requests.order(created_at: :desc)
      @balance = Hr::LeaveBalance.call(current_employee)
    end

    def show
    end

    def new
      @leave_request = current_employee.leave_requests.new(
        leave_type: "annual",
        start_date: Date.current,
        end_date: Date.current
      )
      @balance = Hr::LeaveBalance.call(current_employee)
    end

    def create
      @leave_request = current_employee.leave_requests.new(leave_params.merge(status: "pending"))
      if @leave_request.save
        Notifications.dispatch(:leave_submitted, leave_request: @leave_request)
        redirect_to my_leave_requests_path, notice: "Leave request submitted for approval."
      else
        @balance = Hr::LeaveBalance.call(current_employee)
        render :new, status: :unprocessable_entity
      end
    end

    def cancel
      if @leave_request.status == "pending"
        @leave_request.update!(status: "cancelled")
        redirect_to my_leave_requests_path, notice: "Leave request cancelled."
      else
        redirect_to my_leave_request_path(@leave_request), alert: "Only pending requests can be cancelled."
      end
    end

    private

    def set_leave_request
      @leave_request = current_employee.leave_requests.find(params[:id])
    end

    def leave_params
      params.require(:leave_request).permit(:leave_type, :start_date, :end_date, :reason)
    end
  end
end
