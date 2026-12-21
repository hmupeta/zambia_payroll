require "test_helper"

class MultiEntityConsolidationTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @parent = Tenant.create!(name: "Group PLC", subdomain: "grp_#{SecureRandom.hex(3)}",
                              tpin: "T-G", napsa_employer_no: "N-G", nhima_employer_no: "H-G")
    @sub1 = Tenant.create!(name: "Sub One", subdomain: "s1_#{SecureRandom.hex(3)}",
                            tpin: "T-S1", napsa_employer_no: "N-S1", nhima_employer_no: "H-S1",
                            parent_tenant_id: @parent.id)
    @sub2 = Tenant.create!(name: "Sub Two", subdomain: "s2_#{SecureRandom.hex(3)}",
                            tpin: "T-S2", napsa_employer_no: "N-S2", nhima_employer_no: "H-S2",
                            parent_tenant_id: @parent.id)
  end

  teardown do
    [@sub2, @sub1, @parent].compact.each do |t|
      Apartment::Tenant.drop(t.subdomain) rescue nil
      t.destroy rescue nil
    end
  end

  test "parent lists subsidiaries; subsidiary knows parent" do
    assert_equal 2, @parent.subsidiaries.count
    assert_equal @parent, @sub1.parent
    assert_equal @parent, @sub1.root_tenant
    assert @parent.is_parent?
    assert @sub1.is_subsidiary?
  end

  test "each subsidiary has its own schema isolated" do
    Apartment::Tenant.switch(@sub1.subdomain) { Employee.create!(
      first_name: "A", last_name: "A", nrc: "S1-#{SecureRandom.hex(3)}",
      basic_salary: 5_000, hire_date: Date.current, date_of_birth: Date.new(1990, 1, 1)
    ) }
    Apartment::Tenant.switch(@sub2.subdomain) { Employee.create!(
      first_name: "B", last_name: "B", nrc: "S2-#{SecureRandom.hex(3)}",
      basic_salary: 6_000, hire_date: Date.current, date_of_birth: Date.new(1990, 1, 1)
    ) }

    Apartment::Tenant.switch(@sub1.subdomain) { assert_equal 1, Employee.count }
    Apartment::Tenant.switch(@sub2.subdomain) { assert_equal 1, Employee.count }
    Apartment::Tenant.switch(@parent.subdomain) { assert_equal 0, Employee.count }
  end
end
