module My
  class FamilyController < BaseController
    def show
      @employee = current_employee
      @dependants = @employee.dependants.order(:relationship, :full_name)
      @change_requests = @employee.profile_change_requests.order(created_at: :desc)
      @new_request = ProfileChangeRequest.new
    end

    def create_dependant_request
      payload = params.require(:dependant).permit(
        :full_name, :relationship, :date_of_birth, :gender, :nrc_or_id, :phone, :nhima_beneficiary
      ).to_h

      current_employee.profile_change_requests.create!(
        request_type: "dependant_create",
        payload: payload,
        status: "pending"
      )
      Notifications.dispatch(:profile_change_submitted, request: current_employee.profile_change_requests.last)
      redirect_to my_family_path, notice: "Dependant addition submitted for HR approval."
    end

    def update_dependant_request
      dep = current_employee.dependants.find(params[:id])
      payload = params.require(:dependant).permit(
        :full_name, :relationship, :date_of_birth, :gender, :nrc_or_id, :phone, :nhima_beneficiary
      ).to_h

      current_employee.profile_change_requests.create!(
        request_type: "dependant_update",
        target_id: dep.id,
        payload: payload,
        status: "pending"
      )
      Notifications.dispatch(:profile_change_submitted, request: current_employee.profile_change_requests.last)
      redirect_to my_family_path, notice: "Dependant update submitted for HR approval."
    end

    def destroy_dependant_request
      dep = current_employee.dependants.find(params[:id])
      current_employee.profile_change_requests.create!(
        request_type: "dependant_destroy",
        target_id: dep.id,
        payload: {},
        status: "pending"
      )
      Notifications.dispatch(:profile_change_submitted, request: current_employee.profile_change_requests.last)
      redirect_to my_family_path, notice: "Dependant removal submitted for HR approval."
    end

    def create_contact_request
      payload = params.require(:contact).permit(
        :next_of_kin_name, :next_of_kin_relationship, :next_of_kin_phone,
        :residential_address, :postal_address
      ).to_h

      current_employee.profile_change_requests.create!(
        request_type: "contact_update",
        payload: payload,
        status: "pending"
      )
      Notifications.dispatch(:profile_change_submitted, request: current_employee.profile_change_requests.last)
      redirect_to my_family_path, notice: "Contact update submitted for HR approval."
    end
  end
end
