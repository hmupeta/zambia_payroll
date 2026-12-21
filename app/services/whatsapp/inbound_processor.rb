module Whatsapp
  class InboundProcessor
    Result = Data.define(:replied, :message)

    def self.call(tenant:, payload:)
      new(tenant: tenant, payload: payload).call
    end

    def initialize(tenant:, payload:)
      @tenant = tenant
      @payload = payload
    end

    def call
      parsed = extract_message
      return Result.new(replied: false, message: "no message") if parsed.nil?

      phone = normalize_phone(parsed[:from])
      body = parsed[:body].to_s.strip
      provider_msg_id = parsed[:message_id]

      employee = Employee.find_by(whatsapp_number: phone)

      unless employee && employee.whatsapp_verified?
        log_inbound(nil, phone, body, provider_msg_id, nil)
        send_reply(phone, "This number is not registered with #{@tenant.name} payroll. Contact your HR team.", nil, nil)
        return Result.new(replied: true, message: "unregistered")
      end

      session = WhatsappSession.find_or_initialize_by(phone_number: phone)
      session.employee_id = employee.id
      session.state       ||= "idle"
      session.context     ||= {}
      session.last_active_at = Time.current
      session.save!

      log_inbound(employee, phone, body, provider_msg_id, session)

      reply = if Whatsapp::Flows::LeaveApplication::STATES.include?(session.state)
                Whatsapp::Flows::LeaveApplication.handle_reply(
                  session: session, body: body, tenant: @tenant, employee: employee
                )
              else
                Whatsapp::CommandRouter.call(
                  employee: employee, session: session, body: body, tenant: @tenant
                )
              end

      if reply.present?
        send_reply(phone, reply, employee, session)
        Result.new(replied: true, message: "replied")
      else
        Result.new(replied: false, message: "no reply")
      end
    end

    private

    def extract_message
      entry = @payload["entry"]&.first
      return nil unless entry
      change = entry["changes"]&.first
      return nil unless change
      value = change["value"]
      return nil unless value
      msg = value["messages"]&.first
      return nil unless msg
      {
        from: msg["from"],
        body: msg.dig("text", "body"),
        message_id: msg["id"]
      }
    end

    def normalize_phone(phone)
      raw = phone.to_s
      digits = raw.gsub(/\D/, "")
      raw.start_with?("+") ? raw : "+#{digits}"
    end

    def log_inbound(employee, phone, body, provider_msg_id, session)
      WhatsappMessage.create!(
        employee: employee,
        whatsapp_session: session,
        phone_number: phone,
        direction: "in",
        body: body,
        provider: @tenant.whatsapp_provider.presence || "sandbox",
        provider_message_id: provider_msg_id,
        received_at: Time.current
      )
    end

    def send_reply(to, body, employee, session)
      adapter = Whatsapp::Adapters.for(@tenant)
      result  = adapter.send_message(to: to, body: body)

      WhatsappMessage.create!(
        employee: employee,
        whatsapp_session: session,
        phone_number: to,
        direction: "out",
        body: body,
        provider: adapter.provider_name,
        provider_message_id: result[:message_id],
        sent_at: Time.current
      )
    end
  end
end
