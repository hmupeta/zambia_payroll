module Whatsapp
  module Flows
    class LeaveApplication
      STATES = %w[leave_apply_type leave_apply_start leave_apply_end leave_apply_reason leave_apply_confirm].freeze

      LEAVE_TYPE_MAP = {
        "1" => "annual", "annual" => "annual", "annual leave" => "annual",
        "2" => "sick", "sick" => "sick", "sick leave" => "sick",
        "3" => "maternity", "maternity" => "maternity",
        "4" => "compassionate", "compassionate" => "compassionate",
        "5" => "unpaid", "unpaid" => "unpaid"
      }.freeze

      OTHER_COMMANDS = %w[help ? menu payslip payslips balance leave status].freeze

      def self.start(employee:, session:, tenant:)
        balance = Hr::LeaveBalance.call(employee)
        session.update!(
          state: "leave_apply_type",
          context: {
            "balance_available" => balance.available,
            "balance_accrued" => balance.accrued
          }
        )
        "Apply for Leave\n\nAvailable annual balance: #{balance.available} days\n\n" \
        "Which type?\n" \
        "1. Annual\n" \
        "2. Sick\n" \
        "3. Maternity\n" \
        "4. Compassionate\n" \
        "5. Unpaid\n\n" \
        "Reply with a number or the leave name. Send CANCEL to abort."
      end

      def self.handle_reply(session:, body:, tenant:, employee:)
        input = body.to_s.strip
        cmd   = input.downcase

        return cancel(session) if cmd == "cancel"

        # Allow other commands to exit the flow
        if OTHER_COMMANDS.include?(cmd)
          session.update!(state: "idle", context: {})
          return Whatsapp::CommandRouter.call(employee: employee, session: session, body: body, tenant: tenant)
        end

        case session.state
        when "leave_apply_type"    then handle_type(session, input)
        when "leave_apply_start"   then handle_start(session, input)
        when "leave_apply_end"     then handle_end(session, input)
        when "leave_apply_reason"  then handle_reason(session, input)
        when "leave_apply_confirm" then handle_confirm(session, input, tenant, employee)
        else
          cancel(session)
        end
      end

      def self.handle_type(session, input)
        leave_type = LEAVE_TYPE_MAP[input.downcase.strip]
        return "Unknown type. Reply 1–5 or the name (e.g. annual). Send CANCEL to abort." if leave_type.nil?

        session.update!(
          state: "leave_apply_start",
          context: session.context.merge("leave_type" => leave_type)
        )
        "Got it: #{leave_type.humanize} leave.\n\n" \
        "Start date? Use YYYY-MM-DD (e.g. 2026-12-21)."
      end

      def self.handle_start(session, input)
        date = Date.parse(input) rescue nil
        return "Invalid date '#{input}'. Use YYYY-MM-DD." if date.nil?

        session.update!(
          state: "leave_apply_end",
          context: session.context.merge("start_date" => date.to_s)
        )
        "Start: #{date.strftime('%a %d %b %Y')}.\n\nEnd date? (YYYY-MM-DD)"
      end

      def self.handle_end(session, input)
        date = Date.parse(input) rescue nil
        return "Invalid date '#{input}'. Use YYYY-MM-DD." if date.nil?

        start_date = Date.parse(session.context["start_date"])
        return "End date must be on or after #{start_date}." if date < start_date

        session.update!(
          state: "leave_apply_reason",
          context: session.context.merge("end_date" => date.to_s)
        )
        "End: #{date.strftime('%a %d %b %Y')}.\n\nReason? (reply SKIP for none)"
      end

      def self.handle_reason(session, input)
        reason = input.downcase == "skip" ? "" : input.to_s

        preview = LeaveRequest.new(
          employee: session.employee,
          leave_type: session.context["leave_type"],
          start_date: Date.parse(session.context["start_date"]),
          end_date: Date.parse(session.context["end_date"])
        )
        preview.valid?

        session.update!(
          state: "leave_apply_confirm",
          context: session.context.merge("reason" => reason)
        )
        "Please confirm:\n" \
        "• Type: #{session.context['leave_type'].humanize}\n" \
        "• Dates: #{preview.start_date} → #{preview.end_date}\n" \
        "• Days: #{preview.days} working day#{preview.days == 1 ? '' : 's'}\n" \
        "• Reason: #{reason.presence || '(none)'}\n\n" \
        "Reply YES to submit or NO to cancel."
      end

      def self.handle_confirm(session, input, tenant, employee)
        if input.downcase.match?(/\A(yes|y|confirm|ok)\z/)
          lr = employee.leave_requests.new(
            leave_type: session.context["leave_type"],
            start_date: Date.parse(session.context["start_date"]),
            end_date:   Date.parse(session.context["end_date"]),
            reason:     session.context["reason"].presence,
            status:     "pending"
          )
          if lr.save
            Notifications.dispatch(:leave_submitted, leave_request: lr)
            session.update!(state: "idle", context: {})
            "✓ Leave request ##{lr.id} submitted for approval.\n" \
            "#{lr.leave_type.humanize}, #{lr.start_date} → #{lr.end_date} (#{lr.days} days).\n" \
            "You'll be notified once reviewed."
          else
            session.update!(state: "idle", context: {})
            "Could not submit: #{lr.errors.full_messages.to_sentence}"
          end
        elsif input.downcase.match?(/\A(no|n|cancel)\z/)
          cancel(session)
        else
          "Reply YES to confirm or NO to cancel."
        end
      end

      def self.cancel(session)
        session.update!(state: "idle", context: {})
        "Leave application cancelled. Send HELP for other commands."
      end
    end
  end
end
