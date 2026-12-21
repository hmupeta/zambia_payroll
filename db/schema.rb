# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_21_194308) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "api_tokens", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "name", null: false
    t.string "token_digest", null: false
    t.datetime "last_used_at"
    t.datetime "expires_at"
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_api_tokens_on_employee_id"
    t.index ["token_digest"], name: "index_api_tokens_on_token_digest", unique: true
  end

  create_table "attendance_entries", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.date "work_date", null: false
    t.datetime "clock_in_at", null: false
    t.datetime "clock_out_at"
    t.decimal "clock_in_lat", precision: 10, scale: 6
    t.decimal "clock_in_lng", precision: 10, scale: 6
    t.decimal "clock_out_lat", precision: 10, scale: 6
    t.decimal "clock_out_lng", precision: 10, scale: 6
    t.decimal "hours_worked", precision: 6, scale: 2, default: "0.0"
    t.decimal "overtime_hours", precision: 6, scale: 2, default: "0.0"
    t.string "status", default: "clocked_in", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id", "work_date"], name: "idx_attendance_emp_date", unique: true
    t.index ["employee_id"], name: "index_attendance_entries_on_employee_id"
    t.index ["status"], name: "index_attendance_entries_on_status"
    t.index ["work_date"], name: "index_attendance_entries_on_work_date"
  end

  create_table "audit_events", force: :cascade do |t|
    t.bigint "user_id"
    t.string "user_email"
    t.string "action", null: false
    t.string "subject_type"
    t.bigint "subject_id"
    t.string "http_method"
    t.string "path"
    t.string "ip"
    t.jsonb "metadata", default: {}, null: false
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["action"], name: "index_audit_events_on_action"
    t.index ["occurred_at"], name: "index_audit_events_on_occurred_at"
    t.index ["subject_type", "subject_id"], name: "index_audit_events_on_subject_type_and_subject_id"
    t.index ["user_id"], name: "index_audit_events_on_user_id"
  end

  create_table "candidates", force: :cascade do |t|
    t.bigint "job_requisition_id", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "email"
    t.string "phone"
    t.string "nrc"
    t.string "stage", default: "applied", null: false
    t.string "source"
    t.text "notes"
    t.datetime "applied_at"
    t.datetime "rejected_at"
    t.datetime "hired_at"
    t.text "rejected_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_requisition_id", "stage"], name: "index_candidates_on_job_requisition_id_and_stage"
    t.index ["job_requisition_id"], name: "index_candidates_on_job_requisition_id"
    t.index ["stage"], name: "index_candidates_on_stage"
  end

  create_table "dependants", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "full_name", null: false
    t.string "relationship", default: "child", null: false
    t.date "date_of_birth"
    t.string "gender"
    t.string "nrc_or_id"
    t.string "phone"
    t.boolean "nhima_beneficiary", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_dependants_on_employee_id"
  end

  create_table "disbursement_batches", force: :cascade do |t|
    t.bigint "payroll_run_id", null: false
    t.string "bank_key", null: false
    t.string "filename", null: false
    t.string "file_sha256"
    t.decimal "total_amount", precision: 15, scale: 2, default: "0.0", null: false
    t.integer "line_count", default: 0, null: false
    t.string "status", default: "generated", null: false
    t.datetime "generated_at"
    t.datetime "uploaded_at"
    t.bigint "uploaded_by_id"
    t.string "bank_reference"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "channel", default: "bank_file", null: false
    t.bigint "parent_batch_id"
    t.datetime "submitted_at"
    t.string "provider_batch_ref"
    t.index ["parent_batch_id"], name: "index_disbursement_batches_on_parent_batch_id"
    t.index ["payroll_run_id"], name: "index_disbursement_batches_on_payroll_run_id"
  end

  create_table "disbursement_lines", force: :cascade do |t|
    t.bigint "disbursement_batch_id", null: false
    t.bigint "payslip_id", null: false
    t.string "beneficiary_name", null: false
    t.string "account_number"
    t.string "bank_name"
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "reference", null: false
    t.string "status", default: "pending", null: false
    t.string "bank_txn_ref"
    t.string "failure_reason"
    t.datetime "paid_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "provider_txn_id"
    t.string "payment_method", default: "bank", null: false
    t.string "wallet_number"
    t.integer "attempt", default: 1, null: false
    t.index ["disbursement_batch_id"], name: "index_disbursement_lines_on_disbursement_batch_id"
    t.index ["payslip_id"], name: "index_disbursement_lines_on_payslip_id"
    t.index ["reference"], name: "index_disbursement_lines_on_reference", unique: true
    t.index ["status"], name: "index_disbursement_lines_on_status"
  end

  create_table "disciplinary_actions", force: :cascade do |t|
    t.bigint "disciplinary_case_id", null: false
    t.string "action_type", null: false
    t.date "effective_from", null: false
    t.date "effective_to"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["disciplinary_case_id"], name: "index_disciplinary_actions_on_disciplinary_case_id"
  end

  create_table "disciplinary_cases", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "case_type", default: "disciplinary", null: false
    t.string "category", default: "misconduct", null: false
    t.string "employment_code_section"
    t.text "description", null: false
    t.date "incident_date"
    t.datetime "reported_at", null: false
    t.string "status", default: "reported", null: false
    t.string "severity"
    t.datetime "decided_at"
    t.text "decision"
    t.date "appeal_deadline"
    t.text "appeal_decision"
    t.datetime "closed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["case_type"], name: "index_disciplinary_cases_on_case_type"
    t.index ["employee_id", "status"], name: "index_disciplinary_cases_on_employee_id_and_status"
    t.index ["employee_id"], name: "index_disciplinary_cases_on_employee_id"
    t.index ["status"], name: "index_disciplinary_cases_on_status"
  end

  create_table "employees", force: :cascade do |t|
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "nrc", null: false
    t.string "tpin"
    t.string "napsa_number"
    t.string "nhima_number"
    t.decimal "basic_salary", precision: 12, scale: 2, null: false
    t.decimal "housing_allowance", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "transport_allowance", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "other_allowances", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "overtime", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "bonus", precision: 12, scale: 2, default: "0.0", null: false
    t.boolean "disabled", default: false, null: false
    t.string "status", default: "active", null: false
    t.date "hire_date", null: false
    t.date "termination_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "date_of_birth"
    t.string "initials"
    t.string "gender"
    t.string "nationality"
    t.string "marital_status"
    t.text "residential_address"
    t.text "postal_address"
    t.string "passport_number"
    t.string "passport_country"
    t.string "pension_number"
    t.text "previous_employment_details"
    t.string "job_title"
    t.string "nature_of_employment", default: "permanent"
    t.string "place_of_engagement"
    t.string "working_hours"
    t.string "bank_name"
    t.string "bank_branch"
    t.string "bank_account_number"
    t.string "next_of_kin_name"
    t.string "next_of_kin_relationship"
    t.string "next_of_kin_phone"
    t.integer "dependants_count", default: 0
    t.string "email_address"
    t.string "password_digest"
    t.boolean "portal_active", default: false, null: false
    t.bigint "user_id"
    t.bigint "line_manager_id"
    t.string "payment_method", default: "bank", null: false
    t.string "mobile_money_provider"
    t.string "mobile_money_number"
    t.string "whatsapp_number"
    t.boolean "whatsapp_verified", default: false, null: false
    t.index ["email_address"], name: "index_employees_on_email_address", unique: true
    t.index ["line_manager_id"], name: "index_employees_on_line_manager_id"
    t.index ["napsa_number"], name: "index_employees_on_napsa_number"
    t.index ["nrc"], name: "index_employees_on_nrc", unique: true
    t.index ["status"], name: "index_employees_on_status"
    t.index ["tpin"], name: "index_employees_on_tpin"
    t.index ["user_id"], name: "index_employees_on_user_id"
    t.index ["whatsapp_number"], name: "index_employees_on_whatsapp_number"
  end

  create_table "grievance_meetings", force: :cascade do |t|
    t.bigint "disciplinary_case_id", null: false
    t.datetime "scheduled_at", null: false
    t.string "attendees"
    t.text "notes"
    t.string "outcome"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["disciplinary_case_id"], name: "index_grievance_meetings_on_disciplinary_case_id"
    t.index ["scheduled_at"], name: "index_grievance_meetings_on_scheduled_at"
  end

  create_table "intercompany_allocations", force: :cascade do |t|
    t.bigint "parent_tenant_id", null: false
    t.bigint "subsidiary_tenant_id", null: false
    t.integer "period_year", null: false
    t.integer "period_month", null: false
    t.string "service_description", null: false
    t.string "basis", default: "flat", null: false
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["parent_tenant_id", "period_year", "period_month"], name: "idx_intercompany_period"
    t.index ["subsidiary_tenant_id"], name: "index_intercompany_allocations_on_subsidiary_tenant_id"
  end

  create_table "interviews", force: :cascade do |t|
    t.bigint "candidate_id", null: false
    t.datetime "scheduled_at", null: false
    t.integer "duration_minutes", default: 60, null: false
    t.string "interviewer_name"
    t.string "mode", default: "in_person", null: false
    t.text "notes"
    t.string "outcome", default: "pending", null: false
    t.datetime "conducted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["candidate_id"], name: "index_interviews_on_candidate_id"
    t.index ["outcome"], name: "index_interviews_on_outcome"
    t.index ["scheduled_at"], name: "index_interviews_on_scheduled_at"
  end

  create_table "job_requisitions", force: :cascade do |t|
    t.string "title", null: false
    t.string "department"
    t.string "location"
    t.string "employment_type", default: "permanent", null: false
    t.decimal "salary_min", precision: 12, scale: 2
    t.decimal "salary_max", precision: 12, scale: 2
    t.text "description"
    t.text "requirements"
    t.string "status", default: "open", null: false
    t.date "opened_at", null: false
    t.date "closed_at"
    t.bigint "hired_candidate_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["opened_at"], name: "index_job_requisitions_on_opened_at"
    t.index ["status"], name: "index_job_requisitions_on_status"
  end

  create_table "leave_requests", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "leave_type", default: "annual", null: false
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.integer "days", default: 0, null: false
    t.text "reason"
    t.string "status", default: "pending", null: false
    t.integer "decided_by_id"
    t.datetime "decided_at"
    t.text "decision_note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "line_manager_id"
    t.string "manager_status", default: "pending", null: false
    t.bigint "manager_decided_by_id"
    t.datetime "manager_decided_at"
    t.text "manager_note"
    t.index ["employee_id", "status"], name: "index_leave_requests_on_employee_id_and_status"
    t.index ["employee_id"], name: "index_leave_requests_on_employee_id"
    t.index ["start_date"], name: "index_leave_requests_on_start_date"
  end

  create_table "onboarding_checklists", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.date "hire_date", null: false
    t.date "probation_end_date"
    t.string "status", default: "in_progress", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_onboarding_checklists_on_employee_id", unique: true
    t.index ["status"], name: "index_onboarding_checklists_on_status"
  end

  create_table "onboarding_tasks", force: :cascade do |t|
    t.bigint "onboarding_checklist_id", null: false
    t.string "category", default: "hr", null: false
    t.string "title", null: false
    t.text "description"
    t.string "assigned_to_role"
    t.date "due_date"
    t.datetime "completed_at"
    t.bigint "completed_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["onboarding_checklist_id", "completed_at"], name: "idx_onboarding_pending"
    t.index ["onboarding_checklist_id"], name: "index_onboarding_tasks_on_onboarding_checklist_id"
  end

  create_table "paye_bands", force: :cascade do |t|
    t.integer "band_order", null: false
    t.decimal "lower_bound", precision: 12, scale: 2, null: false
    t.decimal "upper_bound", precision: 12, scale: 2
    t.decimal "rate", precision: 6, scale: 5, null: false
    t.date "effective_from", null: false
    t.date "effective_to"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["band_order", "effective_from"], name: "index_paye_bands_on_band_order_and_effective_from", unique: true
  end

  create_table "payroll_runs", force: :cascade do |t|
    t.integer "period_year", null: false
    t.integer "period_month", null: false
    t.string "status", default: "draft", null: false
    t.datetime "processed_at"
    t.datetime "locked_at"
    t.decimal "total_gross", precision: 15, scale: 2, default: "0.0"
    t.decimal "total_napsa_employee", precision: 15, scale: 2, default: "0.0"
    t.decimal "total_napsa_employer", precision: 15, scale: 2, default: "0.0"
    t.decimal "total_paye", precision: 15, scale: 2, default: "0.0"
    t.decimal "total_nhima_employee", precision: 15, scale: 2, default: "0.0"
    t.decimal "total_nhima_employer", precision: 15, scale: 2, default: "0.0"
    t.decimal "total_sdl_employer", precision: 15, scale: 2, default: "0.0"
    t.decimal "total_net", precision: 15, scale: 2, default: "0.0"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "cutoff_date"
    t.date "payment_date"
    t.integer "submitted_by_id"
    t.datetime "submitted_at"
    t.integer "approved_by_id"
    t.datetime "approved_at"
    t.integer "rejected_by_id"
    t.datetime "rejected_at"
    t.text "rejection_reason"
    t.decimal "total_wc_employer", precision: 15, scale: 2, default: "0.0"
    t.index ["period_year", "period_month"], name: "index_payroll_runs_on_period_year_and_period_month", unique: true
    t.index ["status"], name: "index_payroll_runs_on_status"
  end

  create_table "payroll_settings", force: :cascade do |t|
    t.integer "default_cutoff_day", default: 25, null: false
    t.integer "default_payment_day", default: 28, null: false
    t.string "currency", default: "ZMW", null: false
    t.boolean "require_maker_checker", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "gl_mappings", default: {}, null: false
    t.decimal "standard_working_hours_per_day", precision: 5, scale: 2, default: "8.0", null: false
    t.integer "working_days_per_month", default: 22, null: false
    t.decimal "overtime_multiplier", precision: 5, scale: 2, default: "1.5", null: false
    t.boolean "auto_attendance_overtime", default: true, null: false
    t.integer "bank_change_cooling_days", default: 7, null: false
    t.boolean "skip_public_holidays_for_leave", default: true, null: false
    t.decimal "sdl_training_budget_pct", precision: 5, scale: 2, default: "20.0", null: false
  end

  create_table "payslips", force: :cascade do |t|
    t.bigint "payroll_run_id", null: false
    t.bigint "employee_id", null: false
    t.string "employee_name", null: false
    t.string "status", default: "calculated", null: false
    t.decimal "gross_pay", precision: 12, scale: 2, null: false
    t.decimal "basic_salary", precision: 12, scale: 2, null: false
    t.decimal "napsa_insurable_earnings", precision: 12, scale: 2, null: false
    t.decimal "napsa_employee", precision: 12, scale: 2, null: false
    t.decimal "napsa_employer", precision: 12, scale: 2, null: false
    t.decimal "chargeable_income", precision: 12, scale: 2, null: false
    t.decimal "paye", precision: 12, scale: 2, null: false
    t.decimal "nhima_employee", precision: 12, scale: 2, null: false
    t.decimal "nhima_employer", precision: 12, scale: 2, null: false
    t.decimal "sdl_employer", precision: 12, scale: 2, null: false
    t.decimal "net_pay", precision: 12, scale: 2, null: false
    t.jsonb "trace", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "wc_employer", precision: 12, scale: 2, default: "0.0"
    t.decimal "overtime", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "housing_allowance", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "transport_allowance", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "other_allowances", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "bonus", precision: 12, scale: 2, default: "0.0", null: false
    t.index ["employee_id"], name: "index_payslips_on_employee_id"
    t.index ["payroll_run_id", "employee_id"], name: "index_payslips_on_payroll_run_id_and_employee_id", unique: true
    t.index ["payroll_run_id"], name: "index_payslips_on_payroll_run_id"
    t.index ["status"], name: "index_payslips_on_status"
  end

  create_table "profile_change_requests", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "request_type", null: false
    t.bigint "target_id"
    t.jsonb "payload", default: {}, null: false
    t.string "status", default: "pending", null: false
    t.bigint "reviewed_by_id"
    t.datetime "reviewed_at"
    t.text "review_note"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "effective_at"
    t.datetime "applied_at"
    t.index ["employee_id", "status"], name: "index_profile_change_requests_on_employee_id_and_status"
    t.index ["employee_id"], name: "index_profile_change_requests_on_employee_id"
  end

  create_table "public_holidays", force: :cascade do |t|
    t.string "country_code", default: "ZM", null: false
    t.date "holiday_date", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["country_code", "holiday_date"], name: "idx_holidays_country_date", unique: true
  end

  create_table "statutory_filings", force: :cascade do |t|
    t.bigint "payroll_run_id"
    t.string "filing_type", null: false
    t.integer "period_year", null: false
    t.integer "period_month"
    t.date "due_date", null: false
    t.string "status", default: "pending", null: false
    t.datetime "submitted_at"
    t.string "reference"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["due_date"], name: "index_statutory_filings_on_due_date"
    t.index ["payroll_run_id", "filing_type"], name: "idx_stat_filings_run_type", unique: true
    t.index ["payroll_run_id"], name: "index_statutory_filings_on_payroll_run_id"
    t.index ["status"], name: "index_statutory_filings_on_status"
  end

  create_table "statutory_parameters", force: :cascade do |t|
    t.string "code", null: false
    t.decimal "value", precision: 12, scale: 6, null: false
    t.date "effective_from", null: false
    t.date "effective_to"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code", "effective_from"], name: "index_statutory_parameters_on_code_and_effective_from", unique: true
  end

  create_table "tenants", force: :cascade do |t|
    t.string "name", null: false
    t.string "subdomain", null: false
    t.string "tpin"
    t.string "napsa_employer_no"
    t.string "nhima_employer_no"
    t.string "status", default: "pending", null: false
    t.datetime "provisioned_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "wcfcb_employer_no"
    t.string "wcfcb_sector_code"
    t.decimal "wcfcb_rate", precision: 8, scale: 5, default: "0.005"
    t.string "payout_provider", default: "sandbox"
    t.string "payout_base_url"
    t.string "payout_api_key"
    t.string "payout_api_secret"
    t.string "payout_webhook_secret"
    t.boolean "mobile_money_enabled", default: false, null: false
    t.string "sftp_host"
    t.integer "sftp_port", default: 22
    t.string "sftp_username"
    t.string "sftp_password"
    t.string "sftp_remote_path"
    t.boolean "sftp_enabled", default: false, null: false
    t.decimal "work_lat", precision: 10, scale: 6
    t.decimal "work_lng", precision: 10, scale: 6
    t.integer "work_radius_m", default: 200
    t.boolean "enforce_geofence", default: false, null: false
    t.string "whatsapp_provider", default: "sandbox"
    t.string "whatsapp_phone_number_id"
    t.text "whatsapp_access_token"
    t.string "whatsapp_verify_token"
    t.boolean "whatsapp_enabled", default: false, null: false
    t.bigint "parent_tenant_id"
    t.index ["parent_tenant_id"], name: "index_tenants_on_parent_tenant_id"
    t.index ["subdomain"], name: "index_tenants_on_subdomain", unique: true
    t.index ["tpin"], name: "index_tenants_on_tpin"
  end

  create_table "training_records", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "title", null: false
    t.string "provider"
    t.string "category", default: "technical", null: false
    t.date "start_date", null: false
    t.date "end_date"
    t.decimal "hours", precision: 6, scale: 2
    t.decimal "cost", precision: 12, scale: 2
    t.string "status", default: "planned", null: false
    t.string "certificate_ref"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category"], name: "index_training_records_on_category"
    t.index ["employee_id", "start_date"], name: "index_training_records_on_employee_id_and_start_date"
    t.index ["employee_id"], name: "index_training_records_on_employee_id"
    t.index ["status"], name: "index_training_records_on_status"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "role", default: "admin", null: false
    t.bigint "tenant_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: true, null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.string "totp_secret"
    t.boolean "totp_enabled", default: false, null: false
    t.jsonb "totp_backup_codes", default: [], null: false
    t.integer "failed_login_attempts", default: 0, null: false
    t.datetime "locked_until"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["tenant_id"], name: "index_users_on_tenant_id"
  end

  create_table "webhook_events", force: :cascade do |t|
    t.string "provider", null: false
    t.string "event_id", null: false
    t.string "reference"
    t.string "status"
    t.jsonb "payload", default: {}, null: false
    t.datetime "processed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "event_id"], name: "idx_webhook_events_provider_event", unique: true
    t.index ["reference"], name: "index_webhook_events_on_reference"
  end

  create_table "whatsapp_messages", force: :cascade do |t|
    t.bigint "employee_id"
    t.bigint "whatsapp_session_id"
    t.string "phone_number", null: false
    t.string "direction", null: false
    t.text "body", null: false
    t.string "provider", null: false
    t.string "provider_message_id"
    t.datetime "sent_at"
    t.datetime "received_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_whatsapp_messages_on_employee_id"
    t.index ["phone_number"], name: "index_whatsapp_messages_on_phone_number"
    t.index ["provider_message_id"], name: "index_whatsapp_messages_on_provider_message_id"
    t.index ["whatsapp_session_id"], name: "index_whatsapp_messages_on_whatsapp_session_id"
  end

  create_table "whatsapp_sessions", force: :cascade do |t|
    t.bigint "employee_id", null: false
    t.string "phone_number", null: false
    t.string "state", default: "idle"
    t.jsonb "context", default: {}, null: false
    t.datetime "last_active_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_whatsapp_sessions_on_employee_id"
    t.index ["phone_number"], name: "index_whatsapp_sessions_on_phone_number", unique: true
  end

  add_foreign_key "api_tokens", "employees"
  add_foreign_key "attendance_entries", "employees"
  add_foreign_key "candidates", "job_requisitions"
  add_foreign_key "dependants", "employees"
  add_foreign_key "disbursement_batches", "payroll_runs"
  add_foreign_key "disbursement_lines", "disbursement_batches"
  add_foreign_key "disbursement_lines", "payslips"
  add_foreign_key "disciplinary_actions", "disciplinary_cases"
  add_foreign_key "disciplinary_cases", "employees"
  add_foreign_key "grievance_meetings", "disciplinary_cases"
  add_foreign_key "interviews", "candidates"
  add_foreign_key "leave_requests", "employees"
  add_foreign_key "onboarding_checklists", "employees"
  add_foreign_key "onboarding_tasks", "onboarding_checklists"
  add_foreign_key "payslips", "employees"
  add_foreign_key "payslips", "payroll_runs"
  add_foreign_key "profile_change_requests", "employees"
  add_foreign_key "statutory_filings", "payroll_runs"
  add_foreign_key "training_records", "employees"
  add_foreign_key "users", "tenants"
  add_foreign_key "whatsapp_messages", "employees"
  add_foreign_key "whatsapp_messages", "whatsapp_sessions"
  add_foreign_key "whatsapp_sessions", "employees"
end
