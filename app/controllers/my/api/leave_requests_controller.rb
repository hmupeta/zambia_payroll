module My
  module Api
    class LeaveRequestsController < BaseController
      def index
        lrs = current_employee.leave_requests.order(created_at: :desc)
        render_ok(lrs.map { |lr| serialize(lr) })
      end

      def create
        lr = current_employee.leave_requests.new(leave_params.merge(status: "pending"))
        if lr.save
          Notifications.dispatch(:leave_submitted, leave_request: lr)
          render_ok(serialize(lr), status: :created)
        else
          render_error(lr.errors.full_messages.to_sentence)
        end
      end

      private

      def leave_params
        params.require(:leave_request).permit(:leave_type, :start_date, :end_date, :reason)
      end

      def serialize(lr)
        {
          id: lr.id,
          leave_type: lr.leave_type,
          start_date: lr.start_date.to_s,
          end_date: lr.end_date.to_s,
          days: lr.days,
          status: lr.status,
          manager_status: lr.manager_status,
          reason: lr.reason,
          decision_note: lr.decision_note
        }
      end
    end
  end
end
