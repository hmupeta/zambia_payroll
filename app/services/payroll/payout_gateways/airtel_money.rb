require "securerandom"

module Payroll
  module PayoutGateways
    # Stub adapter — wire real Airtel Money Disbursement API in production
    class AirtelMoney < Base
      def submit_payout(line)
        {
          status: "submitted",
          provider_txn_id: "AIRTEL-#{SecureRandom.hex(4).upcase}",
          message: "Submitted to Airtel Money (stub)"
        }
      end
    end
  end
end
