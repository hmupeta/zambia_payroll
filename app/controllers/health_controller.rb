class HealthController < ActionController::API
  def show
    db_ok   = check_db
    mig_ok  = check_migrations
    jobs_ok = check_jobs
    status  = db_ok ? :ok : :service_unavailable

    render json: {
      status:             db_ok ? "ok" : "degraded",
      time:               Time.current.iso8601,
      environment:        Rails.env,
      db:                 db_ok,
      migrations_pending: !mig_ok,
      jobs_backend:       jobs_ok ? "solid_queue" : "unavailable",
      app_version:        ENV["RENDER_GIT_COMMIT"].presence || "dev"
    }, status: status
  end

  private

  def check_db
    ActiveRecord::Base.connection.execute("SELECT 1")
    true
  rescue StandardError
    false
  end

  def check_migrations
    ActiveRecord::Migration.check_pending! == false
    true
  rescue ActiveRecord::PendingMigrationError
    false
  rescue StandardError
    true
  end

  def check_jobs
    defined?(SolidQueue)
  end
end
