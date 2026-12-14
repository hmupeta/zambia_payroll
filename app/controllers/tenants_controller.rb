class TenantsController < ApplicationController
  # Apex domain only: self-service company signup + schema provisioning
  def new
    @tenant = Tenant.new
  end

  def create
    @tenant = Tenant.new(tenant_params)

    if @tenant.save
      # Tenant callback already provisioned and migrated the schema.
      @tenant.users.create!(
        name: params[:admin_name],
        email_address: params[:admin_email],
        password: params[:admin_password],
        password_confirmation: params[:admin_password],
        role: "admin"
      )

      redirect_to "http://#{@tenant.subdomain}.lvh.me:3000/login",
                  allow_other_host: true,
                  notice: "Company provisioned. Sign in as #{params[:admin_email]}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def tenant_params
    params.require(:tenant).permit(:name, :subdomain, :tpin, :napsa_employer_no, :nhima_employer_no)
  end
end
