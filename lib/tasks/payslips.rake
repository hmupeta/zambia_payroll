namespace :payslips do
  desc "Backfill housing/transport/other allowances + bonus on existing payslips from employee records"
  task backfill_allowances: :environment do
    total = 0
    Tenant.find_each do |tenant|
      Apartment::Tenant.switch(tenant.subdomain) do
        Payslip.find_each do |ps|
          emp = ps.employee
          ps.update_columns(
            housing_allowance:   ps.housing_allowance.to_d > 0 ? ps.housing_allowance : emp.housing_allowance,
            transport_allowance: ps.transport_allowance.to_d > 0 ? ps.transport_allowance : emp.transport_allowance,
            other_allowances:    ps.other_allowances.to_d > 0 ? ps.other_allowances : emp.other_allowances,
            bonus:               ps.bonus.to_d > 0 ? ps.bonus : emp.bonus
          )
          total += 1
        end
      end
    end
    puts "Backfilled #{total} payslip(s)"
  end
end
