require "test_helper"

class BankCoolingTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "Cool Test", subdomain: "cool_#{SecureRandom.hex(3)}",
                              tpin: "T-C", napsa_employer_no: "N", nhima_employer_no: "H")
    Apartment::Tenant.switch(@tenant.subdomain) do
      PayrollSetting.current.update!(bank_change_cooling_days: 7)
      @emp = Employee.create!(
        first_name: "Cool", last_name: "Tester", nrc: "COOL-#{SecureRandom.hex(3)}",
        basic_salary: 5000, hire_date: Date.new(2024, 1, 1),
        date_of_birth: Date.new(1990, 1, 1),
        bank_name: "Old Bank", bank_account_number: "1111111111"
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "bank change approved but deferred until effective_at" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      req = @emp.profile_change_requests.create!(
        request_type: "bank_update",
        payload: { "bank_name" => "FNB", "bank_branch" => "Lusaka", "bank_account_number" => "9999999999" },
        status: "approved",
        effective_at: 3.days.from_now
      )

      refute req.apply_now?
      res = Hr::ApplyProfileChange.call(req)
      assert_equal :deferred, res
      assert_nil req.reload.applied_at
      assert_equal "Old Bank", @emp.reload.bank_name
    end
  end

  test "materializer applies expired cooling requests" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      req = @emp.profile_change_requests.create!(
        request_type: "bank_update",
        payload: { "bank_name" => "FNB", "bank_branch" => "Lusaka", "bank_account_number" => "9999999999" },
        status: "approved",
        effective_at: 1.day.ago
      )

      ProfileChangeRequestMaterializerJob.perform_now

      req.reload
      assert req.applied_at.present?
      assert_equal "FNB", @emp.reload.bank_name
    end
  end
end
