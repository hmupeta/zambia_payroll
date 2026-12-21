# lib/security_headers.rb
class SecurityHeaders
  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, response = @app.call(env)
    # ... add your headers ...
    [status, headers, response]
  end
end