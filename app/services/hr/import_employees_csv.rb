require "csv"

module Hr
  class ImportEmployeesCsv
    Result = Data.define(:created_count, :skipped_count, :errors)

    REQUIRED_COLUMNS = %w[first_name last_name nrc date_of_birth basic_salary hire_date].freeze

    def self.call(io)
      new(io).call
    end

    def initialize(io)
      @io = io
    end

    def call
      created = 0
      skipped = 0
      errors = []

      content = @io.respond_to?(:read) ? @io.read : @io.to_s
      content = content.dup.force_encoding("UTF-8").sub(/\A\xEF\xBB\xBF/, "")

      if content.strip.blank?
        return Result.new(created_count: 0, skipped_count: 0, errors: ["The uploaded CSV file is empty."])
      end

      csv = CSV.parse(content, headers: true, header_converters: ->(h) { h.to_s.strip.downcase.gsub(/\s+/, "_") })

      missing = REQUIRED_COLUMNS - csv.headers.compact
      unless missing.empty?
        return Result.new(created_count: 0, skipped_count: 0, errors: ["Missing required columns: #{missing.join(', ')}"])
      end

      seen_nrcs = {}

      csv.each_with_index do |row, idx|
        line_no = idx + 2
        if row.fields.all?(&:blank?)
          skipped += 1
          next
        end

        nrc = row["nrc"].to_s.strip
        if nrc.present? && seen_nrcs[nrc]
          skipped += 1
          errors << "Row #{line_no}: duplicate NRC '#{nrc}' in file (also on row #{seen_nrcs[nrc]})."
          next
        end
        seen_nrcs[nrc] = line_no if nrc.present?

        if nrc.present? && Employee.exists?(nrc: nrc)
          skipped += 1
          errors << "Row #{line_no}: employee with NRC '#{nrc}' already exists."
          next
        end

        attrs = build_attributes(row, line_no)
        if attrs.is_a?(String)
          skipped += 1
          errors << attrs
          next
        end

        begin
          emp = Employee.new(attrs)
          emp.password = nil if emp.password.blank?
          if emp.save
            created += 1
          else
            skipped += 1
            errors << "Row #{line_no}: #{emp.errors.full_messages.join('; ')}"
          end
        rescue StandardError => e
          skipped += 1
          errors << "Row #{line_no}: #{e.message}"
        end
      end

      Result.new(created_count: created, skipped_count: skipped, errors: errors)
    rescue CSV::MalformedCSVError => e
      Result.new(created_count: 0, skipped_count: 0, errors: ["Malformed CSV: #{e.message}"])
    end

    private

    def build_attributes(row, line_no)
      dob = parse_date(row["date_of_birth"], "date_of_birth", line_no)
      return dob if dob.is_a?(String)

      hire = parse_date(row["hire_date"], "hire_date", line_no)
      return hire if hire.is_a?(String)

      term = parse_date(row["termination_date"], "termination_date", line_no)
      return term if term.is_a?(String)

      basic = parse_decimal(row["basic_salary"])
      if basic.nil? || basic <= 0
        return "Row #{line_no}: basic_salary must be a positive number."
      end

      status = row["status"].to_s.strip.downcase.presence || "active"
      status = "active" unless Employee::STATUSES.include?(status)

      nature = row["nature_of_employment"].to_s.strip.downcase.presence || "permanent"
      nature = "permanent" unless %w[permanent temporary casual contract].include?(nature)

      gender = row["gender"].to_s.strip.presence
      gender = nil unless %w[Male Female].include?(gender)

      {
        first_name: row["first_name"].to_s.strip,
        last_name: row["last_name"].to_s.strip,
        initials: row["initials"].to_s.strip.presence,
        nrc: row["nrc"].to_s.strip,
        tpin: row["tpin"].to_s.strip.presence,
        napsa_number: row["napsa_number"].to_s.strip.presence,
        nhima_number: row["nhima_number"].to_s.strip.presence,
        date_of_birth: dob,
        gender: gender,
        nationality: row["nationality"].to_s.strip.presence || "Zambian",
        marital_status: row["marital_status"].to_s.strip.presence,
        residential_address: row["residential_address"].to_s.strip.presence,
        postal_address: row["postal_address"].to_s.strip.presence,
        passport_number: row["passport_number"].to_s.strip.presence,
        passport_country: row["passport_country"].to_s.strip.presence,
        pension_number: row["pension_number"].to_s.strip.presence,
        job_title: row["job_title"].to_s.strip.presence,
        nature_of_employment: nature,
        place_of_engagement: row["place_of_engagement"].to_s.strip.presence,
        working_hours: row["working_hours"].to_s.strip.presence,
        status: status,
        hire_date: hire,
        termination_date: term,
        basic_salary: basic,
        housing_allowance: parse_decimal(row["housing_allowance"]) || 0,
        transport_allowance: parse_decimal(row["transport_allowance"]) || 0,
        other_allowances: parse_decimal(row["other_allowances"]) || 0,
        overtime: parse_decimal(row["overtime"]) || 0,
        bonus: parse_decimal(row["bonus"]) || 0,
        bank_name: row["bank_name"].to_s.strip.presence,
        bank_branch: row["bank_branch"].to_s.strip.presence,
        bank_account_number: row["bank_account_number"].to_s.strip.presence,
        next_of_kin_name: row["next_of_kin_name"].to_s.strip.presence,
        next_of_kin_relationship: row["next_of_kin_relationship"].to_s.strip.presence,
        next_of_kin_phone: row["next_of_kin_phone"].to_s.strip.presence,
        dependants_count: row["dependants_count"].to_i,
        disabled: %w[1 true yes y].include?(row["disabled"].to_s.strip.downcase),
        portal_active: false
      }
    end

    def parse_date(val, field, line_no)
      s = val.to_s.strip
      return nil if s.blank?

      Date.parse(s)
    rescue ArgumentError
      "Row #{line_no}: invalid #{field} '#{s}' (use YYYY-MM-DD)."
    end

    def parse_decimal(val)
      return nil if val.blank?
      BigDecimal(val.to_s.strip.delete(","))
    rescue ArgumentError
      nil
    end
  end
end
