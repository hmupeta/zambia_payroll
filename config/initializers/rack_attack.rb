class Rack::Attack
  Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new(size: 5.megabytes)

  throttle("login/ip", limit: 10, period: 10.minutes) do |req|
    req.ip if req.path == "/login" && req.post?
  end

  throttle("password_reset/ip", limit: 5, period: 15.minutes) do |req|
    req.ip if req.path == "/password_reset" && req.post?
  end

  throttle("webhooks/ip", limit: 100, period: 1.minute) do |req|
    req.ip if req.path.start_with?("/webhooks/")
  end

  throttle("api_login/ip", limit: 60, period: 10.minutes) do |req|
    req.ip if req.path == "/my/api/login" && req.post?
  end

  self.throttled_responder = lambda do |env|
    match_data   = env["rack.attack.match_data"] || {}
    now          = match_data[:epoch_time]
    retry_after  = (match_data[:period] || 60) - (now % (match_data[:period] || 60))
    [
      429,
      { "Content-Type" => "text/plain", "Retry-After" => retry_after.to_s },
      ["Too many requests. Please wait #{retry_after} seconds and try again.\n"]
    ]
  end
end
