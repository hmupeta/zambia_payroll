module Admin
  class StatutoryParametersController < BaseController
    def index
      @parameters = StatutoryParameter.order(:code, effective_from: :desc)
    end

    def new
      @parameter = StatutoryParameter.new(effective_from: Date.current)
    end

    def create
      @parameter = StatutoryParameter.new(parameter_params)
      if @parameter.save
        redirect_to admin_statutory_parameters_path, notice: "Statutory parameter saved."
      else
        render :new, status: :unprocessable_entity
      end
    end

    private

    def parameter_params
      params.require(:statutory_parameter).permit(:code, :value, :effective_from, :effective_to, :description)
    end
  end
end
