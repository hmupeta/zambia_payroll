module Whatsapp
  module Adapters
    class Sandbox < Base
      def send_message(to:, body:)
        Rails.logger.info("[WhatsApp Sandbox] -> #{to}: #{body}")
        { success: true, message_id: "sbx_#{SecureRandom.hex(8)}" }
      end
    end
  end
end
