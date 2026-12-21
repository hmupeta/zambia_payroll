module My
  module Api
    class SessionsController < ActionController::API
      def create
        email = params[:email_address].to_s.downcase.strip
        password = params[:password].to_s

        employee = Employee.find_by(email_address: email, portal_active: true)

        if employee&.authenticate(password)
          token = employee.api_tokens.create!(name: params[:token_name].presence || "Mobile #{Time.current.strftime('%Y-%m-%d')}")
          render json: {
            ok: true,
            data: {
              token: token.plaintext_token,
              expires_at: token.expires_at,
              employee: {
                id: employee.id,
                first_name: employee.first_name,
                last_name: employee.last_name,
                job_title: employee.job_title,
                full_name: employee.full_name
              }
            }
          }, status: :created
        else
          render json: { ok: false, error: "invalid credentials" }, status: :unauthorized
        end
      end

      def destroy
        auth = request.headers["Authorization"].to_s
        token = auth.sub(/\ABearer\s+/i, "").strip
        api_token = ApiToken.authenticate(token)
        api_token&.revoke!
        render json: { ok: true }, status: :ok
      end
    end
  end
end
