require "prawn"
require "prawn/table"
require "date"

module Payroll
  class GeneratePayslipPdf
    NAVY       = "1B2A41".freeze
    HEADER_BG  = "E8EEF7".freeze
    BORDER_CLR = "CBD5E1".freeze
    TEXT_DARK  = "1E293B".freeze
    TEXT_MUTED = "475569".freeze
    YTD_COLOR  = "64748B".freeze
    NOTE_BG    = "FFF8E1".freeze
    NOTE_BDR   = "F3E5AB".freeze
    NOTE_TEXT  = "5C4B1B".freeze

    def self.call(payslip, tenant)
      new(payslip, tenant).call
    end

    def initialize(payslip, tenant)
      @payslip  = payslip
      @employee = payslip.employee
      @tenant   = tenant
      @run      = payslip.payroll_run
      @trace    = payslip.trace || {}
      @ytd      = Payroll::YearToDateTotals.call(payslip)
    end

    def call
      Prawn::Document.new(page_size: "A4", margin: 44) do |pdf|
        pdf.fill_color TEXT_DARK

        # 1. Top tenant / statutory line
        pdf.text top_header_line, size: 8.5, color: TEXT_MUTED
        pdf.move_down 8

        # 2. Title
        pdf.text "PAYSLIP for #{period_title}", size: 16, style: :bold, color: NAVY
        pdf.text "Year-to-Date: #{@run.period_year} (through #{period_title})", size: 9, color: TEXT_MUTED
        pdf.move_down 10

        # 3. Employee info grid
        pdf.table(employee_info_rows,
                  width: pdf.bounds.width,
                  cell_style: {
                    size: 8.5,
                    padding: [6, 8],
                    borders: [:top, :bottom, :left, :right],
                    border_width: 0.5,
                    border_color: BORDER_CLR,
                    text_color: TEXT_DARK
                  }) do
          columns(0).font_style = :bold
          columns(2).font_style = :bold
        end

        pdf.move_down 14
        table_width = 445
        col_widths = [245, 100, 100]

        # 4. Earnings table
        pdf.table(earnings_rows,
                  width: table_width,
                  position: :center,
                  column_widths: col_widths,
                  cell_style: basic_cell_style) do
          row(0).background_color = HEADER_BG
          row(0).font_style = :bold
          row(-1).font_style = :bold
          columns(1).align = :right
          columns(2).align = :right
          columns(2).text_color = YTD_COLOR
        end

        pdf.move_down 10

        # 5. Deductions (employee) table
        pdf.table(deductions_rows,
                  width: table_width,
                  position: :center,
                  column_widths: col_widths,
                  cell_style: basic_cell_style) do
          row(0).background_color = HEADER_BG
          row(0).font_style = :bold
          row(-1).font_style = :bold
          columns(1).align = :right
          columns(2).align = :right
          columns(2).text_color = YTD_COLOR
        end

        pdf.move_down 12

        # 6. NET PAY banner
        pdf.table([["NET PAY", k_money(@payslip.net_pay)]],
                  width: table_width,
                  position: :center,
                  cell_style: {
                    background_color: NAVY,
                    text_color: "FFFFFF",
                    size: 12.5,
                    font_style: :bold,
                    padding: [11, 12],
                    borders: []
                  }) do
          columns(1).align = :right
        end

        pdf.move_down 4
        pdf.text "Year-to-Date Net Pay (through #{period_title}): #{k_money(@ytd[:net_pay])}",
                 size: 8.5, color: TEXT_MUTED, align: :right

        pdf.move_down 12

        # 7. Employer contributions table
        pdf.table(employer_rows,
                  width: table_width,
                  position: :center,
                  column_widths: col_widths,
                  cell_style: basic_cell_style) do
          row(0).background_color = HEADER_BG
          row(0).font_style = :bold
          columns(1).align = :right
          columns(2).align = :right
          columns(2).text_color = YTD_COLOR
        end

        pdf.move_down 14

        # 8. Footer statutory note box
        pdf.table([[footer_note_text]],
                  width: table_width,
                  position: :center,
                  cell_style: {
                    background_color: NOTE_BG,
                    text_color: NOTE_TEXT,
                    size: 7.5,
                    padding: [8, 10],
                    borders: [:top, :bottom, :left, :right],
                    border_color: NOTE_BDR,
                    border_width: 0.5
                  })
      end.render
    end

    private

    def basic_cell_style
      {
        size: 8.5,
        padding: [6, 8],
        borders: [:top, :bottom, :left, :right],
        border_width: 0.5,
        border_color: BORDER_CLR,
        text_color: TEXT_DARK
      }
    end

    def top_header_line
      parts = [@tenant.name]
      parts << "Plot 1, Demo Road, Lusaka" if @tenant.name.present?
      parts << "TPIN #{@tenant.tpin.presence || '0000000000'}"
      parts << "NAPSA #{@tenant.napsa_employer_no.presence || '000000'}"
      parts << "NHIMA #{@tenant.nhima_employer_no.presence || '000000'}"
      parts.join(" · ")
    end

    def period_title
      Date::MONTHNAMES[@run.period_month] + " #{@run.period_year}"
    end

    def pay_period_range
      start_date = Date.new(@run.period_year, @run.period_month, 1)
      end_date   = start_date.end_of_month
      "#{start_date.strftime('%d %b')} – #{end_date.strftime('%d %b %Y')}"
    end

    def employee_info_rows
      staff_no = "STF-#{@employee.id.to_s.rjust(4, '0')}"
      position = @employee.job_title.presence || @employee.nature_of_employment.to_s.humanize.presence || "—"
      nrc_tpin = "#{@employee.nrc.presence || '—'} / #{@employee.tpin.presence || '—'}"
      bank_str = masked_bank_line

      [
        ["Employee",   @payslip.employee_name, "Staff no.",   staff_no],
        ["Position",   position,               "Pay period",   pay_period_range],
        ["NRC / TPIN", nrc_tpin,               "Bank",         bank_str]
      ]
    end

    def masked_bank_line
      bank = @employee.bank_name.presence || "—"
      acct = @employee.bank_account_number.to_s
      masked = acct.length >= 4 ? "****#{acct[-4..]}" : (acct.presence || "----")
      "#{bank} #{masked}"
    end

    def earnings_rows
      rows = [["Earnings", "This Period", "YTD"]]

      basic     = @payslip.basic_salary.to_d
      housing   = @payslip.housing_allowance.to_d
      transport = @payslip.transport_allowance.to_d
      other     = @payslip.other_allowances.to_d
      overtime  = @payslip.overtime.to_d
      bonus     = @payslip.bonus.to_d

      rows << ["Basic salary", k_money(basic), k_money(@ytd[:basic_salary])]
      rows << ["Housing allowance", k_money(housing), k_money(@ytd[:housing_allowance])] if housing != 0 || @ytd[:housing_allowance] > 0
      rows << ["Transport allowance", k_money(transport), k_money(@ytd[:transport_allowance])] if transport != 0 || @ytd[:transport_allowance] > 0
      rows << ["Other allowances", k_money(other), k_money(@ytd[:other_allowances])] if other != 0 || @ytd[:other_allowances] > 0
      rows << ["Overtime", k_money(overtime), k_money(@ytd[:overtime])] if overtime != 0 || @ytd[:overtime] > 0
      rows << ["Bonus", k_money(bonus), k_money(@ytd[:bonus])] if bonus != 0 || @ytd[:bonus] > 0

      known_sum = basic + housing + transport + other + overtime + bonus
      residual = @payslip.gross_pay.to_d - known_sum
      rows << ["Other earnings (snapshot diff)", k_money(residual), k_money(0)] if residual.abs > BigDecimal("0.01")

      rows << ["Gross pay", k_money(@payslip.gross_pay), k_money(@ytd[:gross_pay])]
      rows
    end

    def deductions_rows
      ceiling = (@trace["napsa_ceiling"] || 37_236).to_d
      napsa_label = "NAPSA 5% (capped at K#{number_delimited(ceiling)})"

      total_deductions = @payslip.napsa_employee.to_d + @payslip.nhima_employee.to_d + @payslip.paye.to_d
      ytd_total = @ytd[:napsa_employee] + @ytd[:nhima_employee] + @ytd[:paye]

      [
        ["Deductions (employee)", "This Period", "YTD"],
        [napsa_label,             k_money(@payslip.napsa_employee), k_money(@ytd[:napsa_employee])],
        ["NHIMA 1%",              k_money(@payslip.nhima_employee), k_money(@ytd[:nhima_employee])],
        ["PAYE (progressive bands)", k_money(@payslip.paye), k_money(@ytd[:paye])],
        ["Total deductions",      k_money(total_deductions), k_money(ytd_total)]
      ]
    end

    def employer_rows
      rows = [["Employer contributions", "This Period", "YTD"]]
      rows << ["NAPSA employer (5% capped)", k_money(@payslip.napsa_employer), k_money(@ytd[:napsa_employer])]
      rows << ["NHIMA employer (1%)",          k_money(@payslip.nhima_employer), k_money(@ytd[:nhima_employer])]
      rows << ["Skills Development Levy (0.5%)", k_money(@payslip.sdl_employer), k_money(@ytd[:sdl_employer])]
      if @payslip.respond_to?(:wc_employer) && (@payslip.wc_employer.to_d > 0 || @ytd[:wc_employer] > 0)
        rows << ["WCFCB employer", k_money(@payslip.wc_employer), k_money(@ytd[:wc_employer])]
      end
      rows
    end

    def footer_note_text
      ceiling = (@trace["napsa_ceiling"] || 37_236).to_d
      as_of   = @trace["as_of"] || Date.new(@run.period_year, @run.period_month, -1)

      "STATUTORY NOTE — Calculated using ZRA PAYE bands (0%/20%/30%/37%), " \
      "NAPSA (5% capped at K#{number_delimited(ceiling)}), NHIMA (1% of basic), " \
      "and SDL (0.5%). Verify rates against ZRA, NAPSA, and NHIMA publications " \
      "for the pay period. Payslip Ref ##{@payslip.id} · " \
      "Chargeable income: #{k_money(@payslip.chargeable_income)} · " \
      "Effective: #{as_of}"
    end

    def k_money(val)
      "K #{number_delimited(val.to_d)}"
    end

    def number_delimited(val)
      whole, frac = format("%.2f", val.to_d).split(".")
      "#{whole.reverse.scan(/\d{1,3}/).join(',').reverse}.#{frac}"
    end
  end
end
