module My
  class ProfilesController < BaseController
    def show
      @employee = current_employee
      @balance = Hr::LeaveBalance.call(current_employee)
      @change_requests = @employee.profile_change_requests.order(created_at: :desc)
    end

    def create_bank_request
      payload = params.require(:bank).permit(:bank_name, :bank_branch, :bank_account_number).to_h

      if payload.values.any?(&:blank?)
        return redirect_to my_profile_path, alert: "Please fill in bank name, branch, and account number."
      end

      current_employee.profile_change_requests.create!(
        request_type: "bank_update",
        payload: payload,
        status: "pending"
      )
      Notifications.dispatch(:profile_change_submitted, request: current_employee.profile_change_requests.last)
      redirect_to my_profile_path, notice: "Bank detail update submitted for HR approval."
    end
  end
end
