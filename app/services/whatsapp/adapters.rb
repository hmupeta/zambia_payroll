module Whatsapp
  module Adapters
    def self.for(tenant)
      provider = (tenant&.whatsapp_provider.presence || "sandbox").to_s.downcase
      klass = case provider
              when "meta_cloud" then MetaCloud
              else Sandbox
              end
      klass.new(tenant)
    end
  end
end
