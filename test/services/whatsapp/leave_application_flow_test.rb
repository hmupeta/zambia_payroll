require "test_helper"

class Whatsapp::LeaveApplicationFlowTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(
      name: "WA Leave Test", subdomain: "wal_#{SecureRandom.hex(3)}",
      tpin: "T-WAL", napsa_employer_no: "N-WAL", nhima_employer_no: "H-WAL",
      whatsapp_provider: "sandbox", whatsapp_enabled: true,
      whatsapp_verify_token: "vt_#{SecureRandom.hex(8)}",
      whatsapp_phone_number_id: "pnid_#{SecureRandom.hex(4)}"
    )

    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(
        first_name: "Flow", last_name: "Tester", nrc: "WAL-#{SecureRandom.hex(3)}",
        basic_salary: 10_000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1),
        whatsapp_number: "+260977000099", whatsapp_verified: true
      )
      @session = WhatsappSession.create!(
        employee: @emp, phone_number: "+260977000099", state: "idle", context: {}
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  # Helper: run any block of queries inside the tenant's schema.
  def in_tenant(&block)
    Apartment::Tenant.switch(@tenant.subdomain, &block)
  end

  def send_message(body)
    payload = {
      "entry" => [{
        "changes" => [{
          "value" => {
            "metadata" => { "phone_number_id" => @tenant.whatsapp_phone_number_id },
            "messages" => [{ "from" => "260977000099", "id" => "wamid.#{SecureRandom.hex(4)}", "text" => { "body" => body } }]
          }
        }]
      }]
    }
    in_tenant { Whatsapp::InboundProcessor.call(tenant: @tenant, payload: payload) }
  end

  # Read helpers — every DB touch goes through in_tenant.
  def session_state
    in_tenant { @session.reload.state }
  end

  def last_out_message_body
    in_tenant { WhatsappMessage.where(direction: "out").order(:id).last&.body }
  end

  def employee_leave_requests
    in_tenant { Employee.find(@emp.id).leave_requests.order(:id).to_a }
  end

  test "full flow: APPLY LEAVE → type → dates → reason → YES creates request" do
    r1 = send_message("APPLY LEAVE")
    assert r1.replied
    assert_match(/Apply for Leave/, last_out_message_body.to_s)
    assert_equal "leave_apply_type", session_state

    r2 = send_message("1")
    assert r2.replied
    assert_equal "leave_apply_start", session_state

    r3 = send_message("2099-12-21")
    assert r3.replied
    assert_equal "leave_apply_end", session_state

    r4 = send_message("2099-12-23")
    assert r4.replied
    assert_equal "leave_apply_reason", session_state

    r5 = send_message("Family visit")
    assert r5.replied
    assert_equal "leave_apply_confirm", session_state
    assert_match(/working day/, last_out_message_body.to_s)

    r6 = send_message("YES")
    assert r6.replied
    assert_equal "idle", session_state

    lr = employee_leave_requests.last
    assert_not_nil lr
    assert_equal "annual", lr.leave_type
    assert_equal Date.new(2099, 12, 21), lr.start_date
    assert_equal Date.new(2099, 12, 23), lr.end_date
    assert_equal "pending", lr.status
  end

  test "CANCEL at any step aborts flow and resets state" do
    send_message("APPLY LEAVE")
    assert_equal "leave_apply_type", session_state

    r = send_message("CANCEL")
    assert r.replied
    assert_equal "idle", session_state
    assert_match(/cancelled/i, last_out_message_body.to_s)
    assert_equal 0, employee_leave_requests.count
  end

  test "OTHER command mid-flow exits flow and runs command" do
    send_message("APPLY LEAVE")
    assert_equal "leave_apply_type", session_state

    r = send_message("BALANCE")
    assert r.replied
    assert_equal "idle", session_state
    assert_match(/Annual leave balance/, last_out_message_body.to_s)
  end

  test "invalid input re-prompts without changing state" do
    send_message("APPLY LEAVE")
    r = send_message("nonsense")
    assert r.replied
    assert_equal "leave_apply_type", session_state
    assert_match(/Unknown type/, last_out_message_body.to_s)
  end
end
