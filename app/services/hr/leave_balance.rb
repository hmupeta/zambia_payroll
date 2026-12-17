module Hr
  class LeaveBalance
    Result = Data.define(:accrued, :taken, :pending, :available, :months_of_service)

    def self.call(employee, as_of: Date.current)
      new(employee, as_of).call
    end

    def initialize(employee, as_of)
      @employee = employee
      @as_of = as_of
    end

    def call
      settlement = Hr::CalculateLeaveAndSeverance.call(@employee, as_of: @as_of)
      accrued = settlement.leave_accrued_days

      annual = @employee.leave_requests.where(leave_type: "annual")
      taken   = annual.where(status: "approved").sum(:days)
      pending = annual.where(status: "pending").sum(:days)

      Result.new(
        accrued: accrued,
        taken: taken,
        pending: pending,
        available: accrued - taken - pending,
        months_of_service: settlement.months_of_service
      )
    end
  end
end
