class TenantsController < ApplicationController
  def new
    @tenant = Tenant.new
  end

  def create
    @tenant = Tenant.new(tenant_params)

    if @tenant.save
      @tenant.users.create!(
        name: params[:admin_name],
        email_address: params[:admin_email].to_s.downcase.strip,
        password: params[:admin_password],
        password_confirmation: params[:admin_password],
        role: "payroll_manager",
        active: true
      )

      # Ensure default tenant-scoped payroll settings exist in the new schema
      Apartment::Tenant.switch(@tenant.subdomain) do
        PayrollSetting.current
      end

      redirect_to "http://#{@tenant.subdomain}.lvh.me:3000/login",
                  allow_other_host: true,
                  notice: "Company workspace provisioned. Sign in as #{params[:admin_email]}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def tenant_params
    params.require(:tenant).permit(:name, :subdomain, :tpin, :napsa_employer_no, :nhima_employer_no, :wcfcb_employer_no, :wcfcb_sector_code, :wcfcb_rate)
  end
end
