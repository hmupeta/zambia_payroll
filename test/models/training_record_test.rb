require "test_helper"

class TrainingRecordTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "TR Test", subdomain: "tr_#{SecureRandom.hex(3)}",
                              tpin: "T-TR", napsa_employer_no: "N", nhima_employer_no: "H")
    Apartment::Tenant.switch(@tenant.subdomain) do
      @emp = Employee.create!(first_name: "TR", last_name: "Tester", nrc: "TR-#{SecureRandom.hex(3)}",
                               basic_salary: 5_000, hire_date: Date.new(2024, 1, 1),
                               date_of_birth: Date.new(1990, 1, 1))
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "validates category, status, title" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      r = TrainingRecord.new(employee: @emp, title: "X", category: "invalid", status: "planned", start_date: Date.current)
      refute r.valid?
      assert r.errors[:category].any?

      good = TrainingRecord.create!(employee: @emp, title: "Fire Safety", category: "safety",
                                     status: "planned", start_date: Date.current, hours: 4, cost: 1200)
      assert good.persisted?
      assert_includes TrainingRecord.for_year(Date.current.year), good
    end
  end
end
