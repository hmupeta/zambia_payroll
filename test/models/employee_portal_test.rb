require "test_helper"

class EmployeePortalTest < ActiveSupport::TestCase
  test "employee can authenticate when portal is active" do
    emp = Employee.create!(
      first_name: "Portal", last_name: "User", nrc: "PORTAL-1",
      basic_salary: 5000, hire_date: Date.new(2025, 1, 1),
      date_of_birth: Date.new(1990, 1, 1),
      email_address: "portal@example.zm",
      password: "password123", password_confirmation: "password123",
      portal_active: true
    )
    assert emp.portal_ready?
    assert emp.authenticate("password123")
    refute emp.authenticate("wrong")
  end
end
