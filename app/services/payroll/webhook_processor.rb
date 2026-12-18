module Payroll
  class WebhookProcessor
    Result = Data.define(:event, :processed, :ignored)

    def self.call(tenant:, provider:, raw_body:, signature:, skip_signature: false)
      new(tenant: tenant, provider: provider, raw_body: raw_body, signature: signature, skip_signature: skip_signature).call
    end

    def initialize(tenant:, provider:, raw_body:, signature:, skip_signature: false)
      @tenant = tenant
      @provider = provider.to_s
      @raw_body = raw_body.to_s
      @signature = signature
      @skip_signature = skip_signature
    end

    def call
      unless @skip_signature
        secret = @tenant.payout_webhook_secret.presence
        unless Payroll::SignatureVerifier.valid?(secret: secret, raw_body: @raw_body, signature: @signature)
          raise ArgumentError, "Invalid webhook signature"
        end
      end

      payload = JSON.parse(@raw_body) rescue {}
      event_id = payload["event_id"].presence || "auto-#{SecureRandom.hex(8)}"

      event = WebhookEvent.find_or_initialize_by(provider: @provider, event_id: event_id)
      if event.persisted? && event.processed_at.present?
        return Result.new(event: event, processed: false, ignored: "duplicate event")
      end

      event.assign_attributes(
        reference: payload["reference"],
        status: payload["status"],
        payload: payload,
        processed_at: Time.current
      )
      event.save!

      ref = payload["reference"].to_s.strip
      status_in = payload["status"].to_s.strip.downcase
      txn = payload["provider_txn_id"].to_s.strip.presence || payload["transaction_id"].to_s.strip.presence
      reason = payload["failure_reason"].to_s.strip.presence

      line = DisbursementLine.find_by(reference: ref)
      if line.nil?
        return Result.new(event: event, processed: false, ignored: "reference not found: #{ref}")
      end

      case status_in
      when "paid", "success", "completed", "settled"
        line.update!(status: "paid", provider_txn_id: txn, paid_at: Time.current, failure_reason: nil)
        Payslip.where(id: line.payslip_id).update_all(status: "paid", updated_at: Time.current)
      when "failed", "rejected", "returned", "error"
        line.update!(status: "failed", provider_txn_id: txn, failure_reason: reason || "Provider rejected payment")
        Payslip.where(id: line.payslip_id).update_all(status: "failed", updated_at: Time.current)
      when "submitted", "pending", "processing"
        line.update!(status: "submitted", provider_txn_id: txn) if line.status == "pending"
      else
        return Result.new(event: event, processed: false, ignored: "unknown status: #{status_in}")
      end

      line.disbursement_batch.recompute_status!
      Result.new(event: event, processed: true, ignored: nil)
    end
  end
end
