class ProfileChangeRequest < ApplicationRecord
  REQUEST_TYPES = %w[dependant_create dependant_update dependant_destroy contact_update bank_update].freeze
  STATUSES      = %w[pending approved rejected cancelled].freeze

  belongs_to :employee
  belongs_to :reviewed_by, class_name: "User", optional: true

  validates :request_type, inclusion: { in: REQUEST_TYPES }
  validates :status,       inclusion: { in: STATUSES }

  scope :pending, -> { where(status: "pending") }

  # --- Cooling-period helpers ---
  def pending_application?
    status == "approved" && applied_at.nil?
  end

  def apply_now?
    effective_at.nil? || effective_at <= Time.current
  end

  def summary
    case request_type
    when "dependant_create"
      "Add dependant: #{payload['full_name']} (#{payload['relationship']})"
    when "dependant_update"
      "Update dependant ##{target_id}: #{payload['full_name']}"
    when "dependant_destroy"
      "Remove dependant ##{target_id}"
    when "contact_update"
      "Update next of kin / contact details"
    when "bank_update"
      masked = payload["bank_account_number"].to_s
      last4 = masked.length >= 4 ? masked[-4..] : masked
      "Update bank details: #{payload['bank_name']} · ****#{last4}"
    else
      request_type.humanize
    end
  end

  # Returns an array of { label:, current:, requested: } hashes for side-by-side review.
  def change_rows
    emp = employee

    case request_type
    when "bank_update"
      [
        { label: "Bank Name",      current: emp.bank_name,           requested: payload["bank_name"] },
        { label: "Bank Branch",    current: emp.bank_branch,         requested: payload["bank_branch"] },
        { label: "Account Number", current: emp.bank_account_number, requested: payload["bank_account_number"] }
      ]
    when "contact_update"
      [
        { label: "Next of Kin Name",    current: emp.next_of_kin_name,         requested: payload["next_of_kin_name"] },
        { label: "Relationship",        current: emp.next_of_kin_relationship, requested: payload["next_of_kin_relationship"] },
        { label: "Emergency Phone",     current: emp.next_of_kin_phone,        requested: payload["next_of_kin_phone"] },
        { label: "Residential Address", current: emp.residential_address,      requested: payload["residential_address"] },
        { label: "Postal Address",      current: emp.postal_address,           requested: payload["postal_address"] }
      ]
    when "dependant_create"
      [
        { label: "Full Name",         current: "—", requested: payload["full_name"] },
        { label: "Relationship",      current: "—", requested: payload["relationship"] },
        { label: "Date of Birth",     current: "—", requested: payload["date_of_birth"] },
        { label: "Gender",            current: "—", requested: payload["gender"] },
        { label: "NRC / Birth Cert",  current: "—", requested: payload["nrc_or_id"] },
        { label: "Phone",             current: "—", requested: payload["phone"] },
        { label: "NHIMA Beneficiary", current: "—", requested: bool_label(payload["nhima_beneficiary"]) }
      ]
    when "dependant_update"
      dep = emp.dependants.find_by(id: target_id)
      [
        { label: "Full Name",         current: dep&.full_name,           requested: payload["full_name"] },
        { label: "Relationship",      current: dep&.relationship,        requested: payload["relationship"] },
        { label: "Date of Birth",     current: dep&.date_of_birth&.to_s, requested: payload["date_of_birth"] },
        { label: "Gender",            current: dep&.gender,              requested: payload["gender"] },
        { label: "NRC / Birth Cert",  current: dep&.nrc_or_id,           requested: payload["nrc_or_id"] },
        { label: "Phone",             current: dep&.phone,               requested: payload["phone"] },
        { label: "NHIMA Beneficiary", current: dep ? bool_label(dep.nhima_beneficiary) : "—", requested: bool_label(payload["nhima_beneficiary"]) }
      ]
    when "dependant_destroy"
      dep = emp.dependants.find_by(id: target_id)
      [
        { label: "Full Name",         current: dep&.full_name || "Dependant ##{target_id}", requested: "REMOVE" },
        { label: "Relationship",      current: dep&.relationship,        requested: "—" },
        { label: "Date of Birth",     current: dep&.date_of_birth&.to_s, requested: "—" },
        { label: "NHIMA Beneficiary", current: dep ? bool_label(dep.nhima_beneficiary) : "—", requested: "—" }
      ]
    else
      []
    end
  end

  private

  def bool_label(val)
    return "No" if val.nil? || val == "" || val == "0" || val == false || val == "false"
    "Yes"
  end
end
