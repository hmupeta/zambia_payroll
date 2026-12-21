class SecurityHeaders
  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, body = @app.call(env)

    headers["X-Frame-Options"]         ||= "SAMEORIGIN"
    headers["X-Content-Type-Options"]  ||= "nosniff"
    headers["Referrer-Policy"]         ||= "strict-origin-when-cross-origin"
    headers["Permissions-Policy"]      ||= "geolocation=(self), camera=(), microphone=()"
    headers["Content-Security-Policy"] ||= [
      "default-src 'self'",
      "script-src 'self' 'unsafe-inline'",
      "style-src 'self' 'unsafe-inline'",
      "img-src 'self' data:",
      "font-src 'self' data:",
      "connect-src 'self'",
      "frame-ancestors 'self'"
    ].join("; ")

    [status, headers, body]
  end
end
