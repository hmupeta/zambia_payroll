module Webhooks
  class DisbursementsController < ActionController::API
    def create
      tenant_subdomain = params[:tenant_subdomain].to_s
      provider = params[:provider].to_s

      tenant = Tenant.find_by(subdomain: tenant_subdomain)
      if tenant.nil?
        return render json: { error: "unknown tenant" }, status: :not_found
      end

      raw = request.raw_post
      signature = request.headers["X-Webhook-Signature"] || request.headers["X-Signature"]

      Apartment::Tenant.switch(tenant.subdomain) do
        res = Payroll::WebhookProcessor.call(
          tenant: tenant,
          provider: provider,
          raw_body: raw,
          signature: signature
        )
        render json: { processed: res.processed, ignored: res.ignored }, status: :ok
      end
    rescue ArgumentError => e
      render json: { error: e.message }, status: :unauthorized
    rescue StandardError => e
      Rails.logger.error("[Webhook] #{e.class}: #{e.message}")
      render json: { error: "processing error" }, status: :internal_server_error
    end
  end
end
