module Notifications
  def self.dispatch(event, **payload)
    Rails.logger.info("[Notifications] #{event} -> #{payload.keys.inspect}")

    case event.to_sym
    when :payslip_ready
      dispatch_payslip_ready(payload[:payslip])
    when :leave_submitted
      dispatch_leave_submitted(payload[:leave_request])
    when :leave_decided
      dispatch_leave_decided(payload[:leave_request])
    when :profile_change_submitted
      dispatch_profile_change_submitted(payload[:request])
    when :profile_change_decided
      dispatch_profile_change_decided(payload[:request])
    when :payroll_submitted
      dispatch_payroll_submitted(payload[:payroll_run], payload[:actor])
    when :payroll_approved
      dispatch_payroll_approved(payload[:payroll_run], payload[:actor])
    when :payroll_rejected
      dispatch_payroll_rejected(payload[:payroll_run], payload[:actor], payload[:reason])
    else
      Rails.logger.warn("[Notifications] unknown event #{event}")
    end
  rescue StandardError => e
    Rails.logger.error("[Notifications] #{event} failed: #{e.class}: #{e.message}")
  end

  # --- helpers ---

  def self.tenant_url(tenant, path = "")
    TenantUrl.for(tenant, path)
  end

  def self.dispatch_payslip_ready(payslip)
    emp = payslip.employee
    return unless emp.email_address.present?
    tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    return unless tenant

    period = "#{payslip.payroll_run.period_year}/#{payslip.payroll_run.period_month.to_s.rjust(2, '0')}"
    NotificationMailer.notify(
      to: emp.email_address,
      subject: "[#{tenant.name}] Payslip ready — #{period}",
      title: "Your payslip for #{period} is ready",
      lines: [
        "Hello #{emp.first_name},",
        "Net pay: <strong>ZMW #{format_money(payslip.net_pay)}</strong>",
        "Log in to your Employee Self-Service portal to view or download the PDF."
      ],
      link_text: "View Payslip",
      link_url: tenant_url(tenant, "/my/payslips/#{payslip.id}")
    ).deliver_now
  end

  def self.dispatch_leave_submitted(lr)
    emp = lr.employee
    manager = emp.line_manager
    tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    return unless tenant

    to = manager&.email_address.presence
    return if to.blank?

    NotificationMailer.notify(
      to: to,
      subject: "[#{tenant.name}] Leave request from #{emp.full_name}",
      title: "Leave request pending your endorsement",
      lines: [
        "<strong>#{emp.full_name}</strong> submitted a #{lr.leave_type.humanize.downcase} leave request.",
        "#{lr.start_date} → #{lr.end_date} (#{lr.days} working day#{lr.days == 1 ? '' : 's'})"
      ],
      link_text: "Review in ESS",
      link_url: tenant_url(tenant, "/my/team_leave_requests")
    ).deliver_now
  end

  def self.dispatch_leave_decided(lr)
    emp = lr.employee
    tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    return unless tenant

    if emp.email_address.present?
      NotificationMailer.notify(
        to: emp.email_address,
        subject: "[#{tenant.name}] Leave #{lr.status}",
        title: "Your leave request was #{lr.status}",
        lines: [
          "#{lr.leave_type.humanize} leave #{lr.start_date} → #{lr.end_date} (#{lr.days} day#{lr.days == 1 ? '' : 's'}).",
          lr.decision_note.present? ? "Note: #{lr.decision_note}" : ""
        ].reject(&:blank?),
        link_text: "View Request",
        link_url: tenant_url(tenant, "/my/leave_requests/#{lr.id}")
      ).deliver_now
    end

    # WhatsApp decision notification (if employee has verified number + tenant enabled)
    wa_body = "Your #{lr.leave_type.humanize.downcase} leave for #{lr.start_date} → #{lr.end_date} was #{lr.status}."
    wa_body += " Note: #{lr.decision_note}" if lr.decision_note.present?
    send_whatsapp(emp, wa_body, tenant)
  end

  def self.dispatch_profile_change_submitted(cr)
    tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    return unless tenant

    tenant.users.active.where(role: %w[payroll_manager hr]).each do |user|
      NotificationMailer.notify(
        to: user.email_address,
        subject: "[#{tenant.name}] Profile change request from #{cr.employee.full_name}",
        title: "Profile change pending HR review",
        lines: [
          "<strong>#{cr.employee.full_name}</strong> submitted: #{cr.summary}"
        ],
        link_text: "Review in Profile Changes",
        link_url: tenant_url(tenant, "/profile_change_requests/#{cr.id}")
      ).deliver_now
    end
  end

  def self.dispatch_profile_change_decided(cr)
    emp = cr.employee
    tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    return unless tenant && emp.email_address.present?

    NotificationMailer.notify(
      to: emp.email_address,
      subject: "[#{tenant.name}] Profile change #{cr.status}",
      title: "Your profile change was #{cr.status}",
      lines: [
        cr.summary,
        cr.review_note.present? ? "HR note: #{cr.review_note}" : ""
      ].reject(&:blank?),
      link_text: "View on Portal",
      link_url: tenant_url(tenant, "/my/profile")
    ).deliver_now
  end

  def self.dispatch_payroll_submitted(run, actor)
    tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    return unless tenant
    period = "#{run.period_year}/#{run.period_month.to_s.rjust(2, '0')}"

    tenant.users.active.where(role: "payroll_manager").each do |mgr|
      NotificationMailer.notify(
        to: mgr.email_address,
        subject: "[#{tenant.name}] Payroll #{period} awaiting your approval",
        title: "Payroll run ready for approval",
        lines: [
          "<strong>#{actor&.name || 'A Payroll Officer'}</strong> submitted the #{period} payroll run.",
          "Total net: ZMW #{format_money(run.total_net)}"
        ],
        link_text: "Review Payroll Run",
        link_url: tenant_url(tenant, "/payroll_runs/#{run.id}")
      ).deliver_now
    end
  end

  def self.dispatch_payroll_approved(run, actor)
    tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    return unless tenant
    submitter = User.find_by(id: run.submitted_by_id)
    return unless submitter

    period = "#{run.period_year}/#{run.period_month.to_s.rjust(2, '0')}"
    NotificationMailer.notify(
      to: submitter.email_address,
      subject: "[#{tenant.name}] Payroll #{period} approved and locked",
      title: "Payroll approved",
      lines: [
        "<strong>#{actor&.name || 'A Payroll Manager'}</strong> approved and locked the #{period} payroll run.",
        "Exports are now available."
      ],
      link_text: "Open Payroll Run",
      link_url: tenant_url(tenant, "/payroll_runs/#{run.id}")
    ).deliver_now
  end

  def self.dispatch_payroll_rejected(run, actor, reason)
    tenant = Tenant.find_by(subdomain: Apartment::Tenant.current)
    return unless tenant
    submitter = User.find_by(id: run.submitted_by_id)
    return unless submitter

    period = "#{run.period_year}/#{run.period_month.to_s.rjust(2, '0')}"
    NotificationMailer.notify(
      to: submitter.email_address,
      subject: "[#{tenant.name}] Payroll #{period} rejected",
      title: "Payroll returned for correction",
      lines: [
        "<strong>#{actor&.name || 'A Payroll Manager'}</strong> rejected the #{period} payroll run.",
        reason.present? ? "Reason: #{reason}" : ""
      ].reject(&:blank?),
      link_text: "Open Payroll Run",
      link_url: tenant_url(tenant, "/payroll_runs/#{run.id}")
    ).deliver_now
  end

  def self.format_money(v)
    whole, frac = format("%.2f", v.to_d).split(".")
    "#{whole.reverse.scan(/\d{1,3}/).join(',').reverse}.#{frac}"
  end
end
