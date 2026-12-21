module My
  module Api
    class BaseController < ActionController::API
      before_action :authenticate_employee!

      private

      def authenticate_employee!
        auth = request.headers["Authorization"].to_s
        token = auth.sub(/\ABearer\s+/i, "").strip
        api_token = ApiToken.authenticate(token)

        if api_token.nil?
          return render json: { error: "unauthorized" }, status: :unauthorized
        end

        @current_employee = api_token.employee
        @current_api_token = api_token
      end

      def current_employee
        @current_employee
      end

      def current_tenant_for_api
        Tenant.find_by(subdomain: Apartment::Tenant.current) || Tenant.first
      end

      def render_ok(data, status: :ok)
        render json: { ok: true, data: data }, status: status
      end

      def render_error(message, status: :unprocessable_entity)
        render json: { ok: false, error: message }, status: status
      end
    end
  end
end
