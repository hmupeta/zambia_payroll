require "securerandom"

module Payroll
  module PayoutGateways
    class Sandbox < Base
      def submit_payout(line)
        {
          status: "submitted",
          provider_txn_id: "SBX-#{SecureRandom.hex(4).upcase}",
          message: "Accepted by sandbox gateway"
        }
      end
    end
  end
end
