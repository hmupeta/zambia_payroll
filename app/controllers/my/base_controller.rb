module My
  class BaseController < ApplicationController
    before_action :require_employee_login!
    before_action :set_tenant
  end
end
