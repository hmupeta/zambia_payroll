require "test_helper"

class DisciplinaryCaseTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "D Test", subdomain: "dc_#{SecureRandom.hex(3)}",
                              tpin: "T-D", napsa_employer_no: "N", nhima_employer_no: "H")
    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(first_name: "D", last_name: "Tester", nrc: "DC-#{SecureRandom.hex(3)}",
                               basic_salary: 5_000, hire_date: Date.new(2024, 1, 1),
                               date_of_birth: Date.new(1990, 1, 1))
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "auto-fills employment code section based on category" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      c = DisciplinaryCase.create!(
        employee: @emp, case_type: "disciplinary", category: "misconduct",
        description: "Late repeatedly", reported_at: Time.current, status: "reported"
      )

      assert_match(/Section 48/, c.employment_code_section)
    end
  end

  test "records decision and creates action" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      c = DisciplinaryCase.create!(
        employee: @emp, case_type: "disciplinary", category: "attendance",
        description: "Repeated lateness", reported_at: Time.current, status: "reported"
      )
      c.update!(status: "decided", decided_at: Time.current, severity: "written_warning", decision: "Written warning issued")
      c.disciplinary_actions.create!(action_type: "written_warning", effective_from: Date.current)

      assert_equal 1, c.disciplinary_actions.count
      assert c.disciplinary_actions.first.action_type == "written_warning"
    end
  end
end
