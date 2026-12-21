require "test_helper"

class OnboardingChecklistTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "O Test", subdomain: "ob_#{SecureRandom.hex(3)}",
                              tpin: "T-O", napsa_employer_no: "N", nhima_employer_no: "H")
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "employee create auto-creates checklist with default tasks" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      emp = Employee.create!(
        first_name: "On", last_name: "Board", nrc: "OB-#{SecureRandom.hex(3)}",
        basic_salary: 5_000, hire_date: Date.current, date_of_birth: Date.new(1990, 1, 1)
      )
      checklist = emp.reload.onboarding_checklist

      assert_not_nil checklist
      assert_equal 13, checklist.onboarding_tasks.count
      assert_equal 0, checklist.progress_percent
      assert_equal "in_progress", checklist.status
    end
  end

  test "completing all tasks marks checklist done" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      emp = Employee.create!(
        first_name: "Comp", last_name: "Lete", nrc: "OB-#{SecureRandom.hex(3)}",
        basic_salary: 5_000, hire_date: Date.current, date_of_birth: Date.new(1990, 1, 1)
      )
      checklist = emp.reload.onboarding_checklist
      checklist.onboarding_tasks.update_all(completed_at: Time.current)

      assert_equal 100, checklist.progress_percent
      assert_equal 13, checklist.completed_count
    end
  end
end
