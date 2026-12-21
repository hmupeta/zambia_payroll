require "net/http"
require "json"

module Whatsapp
  module Adapters
    class MetaCloud < Base
      API_BASE = "https://graph.facebook.com/v18.0".freeze

      def send_message(to:, body:)
        phone_id     = @tenant.whatsapp_phone_number_id
        access_token = @tenant.whatsapp_access_token

        raise "Meta WhatsApp not configured (phone_number_id/access_token missing)" if phone_id.blank? || access_token.blank?

        uri = URI("#{API_BASE}/#{phone_id}/messages")
        req = Net::HTTP::Post.new(uri)
        req["Authorization"] = "Bearer #{access_token}"
        req["Content-Type"]  = "application/json"
        req.body = {
          messaging_product: "whatsapp",
          to: to.to_s.sub(/\A\+/, ""),
          type: "text",
          text: { body: body }
        }.to_json

        res = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.request(req) }

        if res.is_a?(Net::HTTPSuccess)
          parsed = JSON.parse(res.body) rescue {}
          { success: true, message_id: parsed.dig("messages", 0, "id") }
        else
          { success: false, error: "#{res.code}: #{res.body}" }
        end
      end
    end
  end
end
