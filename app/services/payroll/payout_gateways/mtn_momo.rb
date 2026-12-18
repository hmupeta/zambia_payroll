require "securerandom"

module Payroll
  module PayoutGateways
    # Stub adapter — wire real MTN MoMo Disbursement API in production
    class MtnMomo < Base
      def submit_payout(line)
        raise "MTN MoMo not configured: set payout_base_url/api_key/api_secret on tenant" if @tenant.payout_base_url.blank?

        # Real API would POST to #{@tenant.payout_base_url}/disbursement/v1_0/transfer
        # with X-Reference-Id, X-Target-Environment, Authorization headers.
        # For now return accepted state with deterministic sandbox-like id.
        {
          status: "submitted",
          provider_txn_id: "MTN-#{SecureRandom.hex(4).upcase}",
          message: "Submitted to MTN MoMo (stub)"
        }
      end
    end
  end
end
