require "openssl"

module Payroll
  class SignatureVerifier
    def self.valid?(secret:, raw_body:, signature:)
      return true if secret.blank? # allow in sandbox/dev when secret not configured
      return false if signature.blank?

      expected = OpenSSL::HMAC.hexdigest("SHA256", secret, raw_body.to_s)
      ActiveSupport::SecurityUtils.secure_compare(expected, signature.to_s.strip.downcase)
    end
  end
end
