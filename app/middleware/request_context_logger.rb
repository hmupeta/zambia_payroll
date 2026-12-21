class RequestContextLogger
  def initialize(app)
    @app = app
  end

  def call(env)
    tenant  = (Apartment::Tenant.current rescue nil)
    user_id = env["rack.session"]&.dig("user_id")
    req_id  = env["action_dispatch.request_id"]

    tags = []
    tags << "tenant=#{tenant}"    if tenant.present? && tenant != "public"
    tags << "user=#{user_id}"     if user_id.present?
    tags << "req=#{req_id[0, 8]}" if req_id.present?

    if tags.any? && Rails.logger.respond_to?(:tagged)
      Rails.logger.tagged(tags.join(" ")) { @app.call(env) }
    else
      @app.call(env)
    end
  end
end
