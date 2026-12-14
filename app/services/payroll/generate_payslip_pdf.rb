require "prawn"
require "prawn/table"

module Payroll
  class GeneratePayslipPdf
    def self.call(payslip, tenant)
      new(payslip, tenant).call
    end

    def initialize(payslip, tenant)
      @payslip = payslip
      @employee = payslip.employee
      @tenant = tenant
    end

    def call
      Prawn::Document.new(page_size: "A4", margin: 40) do |pdf|
        pdf.text @tenant.name, size: 18, style: :bold
        pdf.text "TPIN: #{@tenant.tpin} | NAPSA: #{@tenant.napsa_employer_no} | NHIMA: #{@tenant.nhima_employer_no}", size: 9
        pdf.move_down 10
        pdf.text "PAYSLIP — #{@payslip.payroll_run.period_year}/#{@payslip.payroll_run.period_month.to_s.rjust(2, '0')}", size: 14, style: :bold
        pdf.move_down 10

        pdf.table([
          ["Employee", @payslip.employee_name, "NRC", @employee.nrc],
          ["TPIN", @employee.tpin.presence || "—", "NAPSA No", @employee.napsa_number.presence || "—"],
          ["NHIMA No", @employee.nhima_number.presence || "—", "Job Title", @employee.job_title.presence || "—"]
        ], width: pdf.bounds.width, cell_style: { size: 9, padding: 4 })

        pdf.move_down 15

        earnings_rows = [
          ["Basic Salary", money(@payslip.basic_salary)],
          ["Housing Allowance", money(@employee.housing_allowance)],
          ["Transport Allowance", money(@employee.transport_allowance)],
          ["Other Allowances", money(@employee.other_allowances)],
          ["Overtime", money(@employee.overtime)],
          ["Bonus", money(@employee.bonus)],
          ["<b>Gross Pay</b>", "<b>#{money(@payslip.gross_pay)}</b>"]
        ]

        deduction_rows = [
          ["NAPSA (5% employee)", money(@payslip.napsa_employee)],
          ["PAYE (ZRA)", money(@payslip.paye)],
          ["NHIMA (1% basic)", money(@payslip.nhima_employee)],
          ["<b>Total Deductions</b>", "<b>#{money(@payslip.napsa_employee + @payslip.paye + @payslip.nhima_employee)}</b>"],
          ["<b>NET PAY</b>", "<b>#{money(@payslip.net_pay)}</b>"]
        ]

        data = [["EARNINGS", "AMOUNT (ZMW)", "DEDUCTIONS", "AMOUNT (ZMW)"]]
        max_rows = [earnings_rows.size, deduction_rows.size].max
        max_rows.times do |i|
          e = earnings_rows[i] || ["", ""]
          d = deduction_rows[i] || ["", ""]
          data << [e[0], e[1], d[0], d[1]]
        end

        pdf.table(data, header: true, width: pdf.bounds.width, cell_style: { size: 9, padding: 5 }) do
          row(0).background_color = "EEEEEE"
          row(0).font_style = :bold
          columns(1).align = :right
          columns(3).align = :right
        end

        pdf.move_down 15
        pdf.text "EMPLOYER CONTRIBUTIONS (Company Cost — Not Deducted from Net Pay)", size: 10, style: :bold
        pdf.move_down 5
        pdf.table([
          ["NAPSA Employer (5%)", money(@payslip.napsa_employer), "NHIMA Employer (1%)", money(@payslip.nhima_employer)],
          ["Skills Dev. Levy (0.5%)", money(@payslip.sdl_employer), "Total Employer Cost", money(@payslip.napsa_employer + @payslip.nhima_employer + @payslip.sdl_employer)]
        ], width: pdf.bounds.width, cell_style: { size: 9, padding: 4 }) do
          columns(1).align = :right
          columns(3).align = :right
        end

        pdf.move_down 15
        pdf.text "Calculation Trace Ref: Payslip ##{@payslip.id} | Chargeable Income: #{money(@payslip.chargeable_income)} | Effective Date: #{@payslip.trace['as_of']}", size: 8, color: "666666"
      end.render
    end

    private

    def money(val)
      format("%.2f", val.to_d)
    end
  end
end
