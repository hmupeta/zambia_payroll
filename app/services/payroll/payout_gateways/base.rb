module Payroll
  module PayoutGateways
    class Base
      def initialize(tenant:, batch:)
        @tenant = tenant
        @batch = batch
      end

      # Returns hash: { status: "submitted"|"paid"|"failed", provider_txn_id:, message: }
      def submit_payout(line)
        raise NotImplementedError
      end

      def provider_name
        self.class.name.demodulize.underscore
      end

      protected

      def http_post(path, body)
        # Production integrations would use Net::HTTP / Faraday with @tenant.payout_base_url,
        # @tenant.payout_api_key, @tenant.payout_api_secret. For sandbox we don't make real calls.
        raise NotImplementedError
      end
    end
  end
end
