module Hr
  class ApplyProfileChange
    def self.call(request)
      new(request).call
    end

    def initialize(request)
      @req = request
      @emp = request.employee
    end

    def call
      # Defer bank changes until their cooling period has elapsed.
      if @req.request_type == "bank_update" && !@req.apply_now?
        Rails.logger.info("[ApplyProfileChange] request #{@req.id} deferred until #{@req.effective_at}")
        return :deferred
      end

      ActiveRecord::Base.transaction do
        case @req.request_type
        when "dependant_create"
          @emp.dependants.create!(permitted_dependant)
        when "dependant_update"
          @emp.dependants.find(@req.target_id).update!(permitted_dependant)
        when "dependant_destroy"
          @emp.dependants.find(@req.target_id).destroy!
        when "contact_update"
          @emp.update!(permitted_contact)
        when "bank_update"
          @emp.update!(permitted_bank)
        else
          raise "Unknown request type #{@req.request_type}"
        end
      end

      @req.update_columns(applied_at: Time.current) if @req.persisted?
      true
    end

    private

    def permitted_dependant
      @req.payload.slice("full_name", "relationship", "date_of_birth", "gender", "nrc_or_id", "phone", "nhima_beneficiary")
    end

    def permitted_contact
      @req.payload.slice("next_of_kin_name", "next_of_kin_relationship", "next_of_kin_phone", "residential_address", "postal_address")
    end

    def permitted_bank
      @req.payload.slice("bank_name", "bank_branch", "bank_account_number")
    end
  end
end
