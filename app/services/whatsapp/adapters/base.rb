module Whatsapp
  module Adapters
    class Base
      def initialize(tenant)
        @tenant = tenant
      end

      def provider_name
        self.class.name.demodulize.underscore
      end

      # Returns { success: true, message_id: "..." } or { success: false, error: "..." }
      def send_message(to:, body:)
        raise NotImplementedError
      end
    end
  end
end
