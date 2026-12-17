module Admin
  class BaseController < ApplicationController
    before_action :require_system_admin!

    private

    def require_system_admin!
      unless current_user&.system_admin?
        redirect_to login_path, alert: "System Admin access required."
      end
    end
  end
end
