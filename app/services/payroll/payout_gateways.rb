module Payroll
  module PayoutGateways
    def self.for(tenant:, batch:)
      provider = tenant&.payout_provider.presence || "sandbox"
      klass = case provider.to_s.downcase
              when "mtn_momo" then MtnMomo
              when "airtel_money" then AirtelMoney
              else Sandbox
              end
      klass.new(tenant: tenant, batch: batch)
    end
  end
end
