module Payroll
  class GroupPayslipsByBank
    def self.call(payroll_run)
      payroll_run.payslips.includes(:employee).group_by do |payslip|
        emp = payslip.employee
        if emp.respond_to?(:payout_bank_key)
          emp.payout_bank_key
        else
          normalize_bank(emp.bank_name)
        end
      end
    end

    def self.normalize_bank(bank_name)
      return "unassigned" if bank_name.blank?

      case bank_name.to_s.downcase
      when /fnb|first national/     then "fnb"
      when /zanaco/                 then "zanaco"
      when /absa/                   then "absa"
      when /stanbic/                then "stanbic"
      when /standard chartered|scb/ then "standard_chartered"
      when /mtn|momo|mobile/        then "mtn_momo"
      else                               bank_name.to_s.downcase.parameterize
      end
    end
  end
end
