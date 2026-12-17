module My
  class ProfilesController < BaseController
    def show
      @employee = current_employee
      @balance = Hr::LeaveBalance.call(current_employee)
    end
  end
end
