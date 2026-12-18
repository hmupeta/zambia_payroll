# Concern to be included in ApplicationController.
# Logs mutating requests to AuditEvent (tenant-scoped).
module Auditable
  extend ActiveSupport::Concern

  included do
    after_action :record_audit_event, if: :should_audit?
  end

  private

  def should_audit?
    %w[POST PATCH PUT DELETE].include?(request.method)
  end

  def record_audit_event
    return unless defined?(AuditEvent)
    return if current_tenant.nil?

    user = (respond_to?(:current_user, true) && current_user) ||
           (respond_to?(:current_employee, true) && current_employee)
    user_id    = user.respond_to?(:id) ? user.id : nil
    user_email = user.respond_to?(:email_address) ? user.email_address : nil

    AuditEvent.create!(
      user_id:      user_id,
      user_email:   user_email,
      action:       "#{controller_name}##{action_name}",
      subject_type: params[:controller].to_s.classify,
      subject_id:   params[:id].presence&.to_i,
      http_method:  request.method,
      path:         request.path,
      ip:           request.remote_ip,
      metadata:     {
        params: request.filtered_parameters.except("authenticity_token", "controller", "action"),
        flash_alert:  flash[:alert],
        flash_notice: flash[:notice]
      },
      occurred_at:  Time.current
    )
  rescue StandardError => e
    Rails.logger.error("[Audit] failed: #{e.class}: #{e.message}")
  end
end
