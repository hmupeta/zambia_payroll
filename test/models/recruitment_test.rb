require "test_helper"

class RecruitmentTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    @tenant = Tenant.create!(name: "Rec Test", subdomain: "rec_#{SecureRandom.hex(3)}",
                              tpin: "T-REC", napsa_employer_no: "N", nhima_employer_no: "H")
    Apartment::Tenant.switch(@tenant.subdomain) do
      @req = JobRequisition.create!(
        title: "Senior Engineer", department: "Engineering", location: "Lusaka",
        employment_type: "permanent", salary_min: 20_000, salary_max: 30_000,
        opened_at: Date.current, status: "open"
      )
    end
  end

  teardown do
    Apartment::Tenant.drop(@tenant.subdomain) rescue nil
    @tenant.destroy rescue nil
  end

  test "requisition opens with valid attributes" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      assert_equal "open", @req.status
      assert_includes JobRequisition.open, @req
    end
  end

  test "requisition rejects inverted salary range" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      bad = JobRequisition.new(title: "X", opened_at: Date.current, salary_min: 5000, salary_max: 3000)
      refute bad.valid?
      assert bad.errors[:salary_max].any?
    end
  end

  test "candidate advances through stages to hired" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      c = @req.candidates.create!(first_name: "Jane", last_name: "Doe", email: "jane@x.zm")
      assert_equal "applied", c.stage

      assert c.advance_stage!; assert_equal "screening", c.reload.stage
      assert c.advance_stage!; assert_equal "interview", c.reload.stage
      assert c.advance_stage!; assert_equal "offer", c.reload.stage
      assert c.advance_stage!; assert_equal "hired", c.reload.stage
      assert_not_nil c.hired_at
      assert_equal c.id, @req.reload.hired_candidate_id

      refute c.advance_stage!, "terminal stage should not advance"
    end
  end

  test "candidate can be rejected and reopened" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      c = @req.candidates.create!(first_name: "John", last_name: "Smith", email: "john@x.zm")
      assert c.reject!("Not qualified")
      assert_equal "rejected", c.reload.stage
      assert_equal "Not qualified", c.rejected_reason

      refute c.reject!, "already rejected"

      assert c.reopen!
      assert_equal "applied", c.reload.stage
      assert_nil c.rejected_reason
    end
  end

  test "interview records outcome" do
    Apartment::Tenant.switch(@tenant.subdomain) do
      c = @req.candidates.create!(first_name: "A", last_name: "B", email: "a@x.zm")
      intv = c.interviews.create!(scheduled_at: 2.days.from_now, interviewer_name: "CTO", mode: "video")

      assert_equal "pending", intv.outcome
      intv.mark_passed!
      assert_equal "passed", intv.reload.outcome
      assert_not_nil intv.conducted_at
    end
  end
end
