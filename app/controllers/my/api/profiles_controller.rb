module My
  module Api
    class ProfilesController < BaseController
      def show
        emp = current_employee
        bal = Hr::LeaveBalance.call(emp)
        render_ok({
          id: emp.id,
          first_name: emp.first_name,
          last_name: emp.last_name,
          full_name: emp.full_name,
          nrc: emp.nrc,
          tpin: emp.tpin,
          napsa_number: emp.napsa_number,
          nhima_number: emp.nhima_number,
          job_title: emp.job_title,
          nature_of_employment: emp.nature_of_employment,
          hire_date: emp.hire_date&.to_s,
          bank_name: emp.bank_name,
          bank_branch: emp.bank_branch,
          bank_account_number: emp.bank_account_number,
          payment_method: emp.payment_method,
          mobile_money_provider: emp.mobile_money_provider,
          mobile_money_number: emp.mobile_money_number,
          leave_balance: {
            accrued: bal.accrued,
            taken: bal.taken,
            pending: bal.pending,
            available: bal.available
          }
        })
      end
    end
  end
end
