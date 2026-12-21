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
    Apartment::Tenant.switch(@tenant.subdomain) do
      Whatsapp::InboundProcessor.call(tenant: @tenant, payload: payload)
    end
  end

  test "full flow: APPLY LEAVE → type → dates → reason → YES creates request" do
    r1 = send_message("APPLY LEAVE")
    assert r1.replied
    out1 = WhatsappMessage.where(direction: "out").last
    assert_match(/Apply for Leave/, out1.body)
    assert_equal "leave_apply_type", @session.reload.state

    r2 = send_message("1")
    assert r2.replied
    assert_equal "leave_apply_start", @session.reload.state

    r3 = send_message("2099-12-21")
    assert r3.replied
    assert_equal "leave_apply_end", @session.reload.state

    r4 = send_message("2099-12-23")
    assert r4.replied
    assert_equal "leave_apply_reason", @session.reload.state

    r5 = send_message("Family visit")
    assert r5.replied
    assert_equal "leave_apply_confirm", @session.reload.state
    out5 = WhatsappMessage.where(direction: "out").last
    assert_match(/working day/, out5.body)

    r6 = send_message("YES")
    assert r6.replied
    assert_equal "idle", @session.reload.state

    lr = @emp.leave_requests.last
    assert_not_nil lr
    assert_equal "annual", lr.leave_type
    assert_equal Date.new(2099, 12, 21), lr.start_date
    assert_equal Date.new(2099, 12, 23), lr.end_date
    assert_equal "pending", lr.status
  end

  test "CANCEL at any step aborts flow and resets state" do
    send_message("APPLY LEAVE")
    assert_equal "leave_apply_type", @session.reload.state

    r = send_message("CANCEL")
    assert r.replied
    assert_equal "idle", @session.reload.state
    out = WhatsappMessage.where(direction: "out").last
    assert_match(/cancelled/i, out.body)
    assert_equal 0, @emp.leave_requests.count
  end

  test "OTHER command mid-flow exits flow and runs command" do
    send_message("APPLY LEAVE")
    assert_equal "leave_apply_type", @session.reload.state

    r = send_message("BALANCE")
    assert r.replied
    assert_equal "idle", @session.reload.state
    out = WhatsappMessage.where(direction: "out").last
    assert_match(/Annual leave balance/, out.body)
  end

  test "invalid input re-prompts without changing state" do
    send_message("APPLY LEAVE")
    r = send_message("nonsense")
    assert r.replied
    assert_equal "leave_apply_type", @session.reload.state
    out = WhatsappMessage.where(direction: "out").last
    assert_match(/Unknown type/, out.body)
  end
end
