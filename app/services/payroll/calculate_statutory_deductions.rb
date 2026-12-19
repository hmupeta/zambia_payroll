# app/services/payroll/calculate_statutory_deductions.rb
module Payroll
  class MissingParameter < StandardError; end

  class CalculateStatutoryDeductions
    Result = Data.define(
      :overtime_used,
      :gross_pay,
      :basic_salary,
      :napsa_insurable_earnings,
      :napsa_employee,
      :napsa_employer,
      :chargeable_income,
      :paye,
      :nhima_employee,
      :nhima_employer,
      :sdl_employer,
      :net_pay,
      :trace
    )

    def self.call(employee, as_of: Date.current, overtime_override: nil)
      new(employee, as_of, overtime_override: overtime_override).call
    end

    def initialize(employee, as_of, overtime_override: nil)
      @employee = employee
      @as_of = as_of
      @overtime_override = overtime_override
    end

    def call
      overtime_used = @overtime_override.nil? ? @employee.overtime.to_d : @overtime_override.to_d
      gross = money(compute_gross(overtime_used))
      basic = money(@employee.basic_salary)

      napsa_rate          = param("napsa_employee_rate")
      napsa_employer_rate = param("napsa_employer_rate")
      napsa_ceiling       = param("napsa_ceiling")
      nhima_rate          = param("nhima_employee_rate")
      nhima_employer_rate = param("nhima_employer_rate")
      sdl_rate            = param("sdl_rate")

      napsa_base = napsa_insurable_earnings(gross)

      # NAPSA is capped at the statutory ceiling. Employee and employer
      # shares are calculated on the same capped base.
      capped_napsa_base = [napsa_base, napsa_ceiling].min
      napsa_employee = round(capped_napsa_base * napsa_rate)
      napsa_employer = round(capped_napsa_base * napsa_employer_rate)

      # Compliance-critical order: NAPSA reduces chargeable income.
      # NHIMA does NOT reduce chargeable income.
      chargeable_income = gross - napsa_employee

      paye, paye_lines = calculate_paye(chargeable_income)

      # NHIMA is 1% of BASIC salary, not gross.
      nhima_employee = round(basic * nhima_rate)
      nhima_employer = round(basic * nhima_employer_rate)

      # SDL is an employer cost, 0.5% of gross.
      sdl_employer = round(gross * sdl_rate)

      net_pay = gross - napsa_employee - paye - nhima_employee

      Result.new(
        overtime_used: overtime_used,
        gross_pay: gross,
        basic_salary: basic,
        napsa_insurable_earnings: napsa_base,
        napsa_employee: napsa_employee,
        napsa_employer: napsa_employer,
        chargeable_income: chargeable_income,
        paye: paye,
        nhima_employee: nhima_employee,
        nhima_employer: nhima_employer,
        sdl_employer: sdl_employer,
        net_pay: net_pay,
        trace: build_trace(
          gross_pay: gross,
          basic_salary: basic,
          napsa_base: napsa_base,
          napsa_ceiling: napsa_ceiling,
          napsa_employee: napsa_employee,
          napsa_employer: napsa_employer,
          chargeable_income: chargeable_income,
          paye_lines: paye_lines,
          paye: paye,
          nhima_employee: nhima_employee,
          nhima_employer: nhima_employer,
          sdl_employer: sdl_employer,
          net_pay: net_pay
        )
      )
    end


    def compute_gross(overtime_amount)
      @employee.basic_salary.to_d + @employee.housing_allowance.to_d + @employee.transport_allowance.to_d +
        @employee.other_allowances.to_d + overtime_amount + @employee.bonus.to_d
    end

    private

    def param(code)
      parameter = StatutoryParameter.current(code, as_of: @as_of)
      raise MissingParameter, "Missing statutory parameter '#{code}' effective #{@as_of}" if parameter.nil?

      parameter.value.to_d
    end

    def napsa_insurable_earnings(gross)
      if @employee.respond_to?(:napsa_insurable_earnings)
        money(@employee.napsa_insurable_earnings)
      else
        gross
      end
    end

    def calculate_paye(chargeable_income)
      bands = PayeBand.for(as_of: @as_of)
      raise MissingParameter, "No PAYE bands effective #{@as_of}" if bands.empty?

      total_tax = BigDecimal("0")
      lines = []

      bands.each do |band|
        lower = band.lower_bound.to_d
        next unless chargeable_income > lower

        upper = band.upper_bound&.to_d
        taxable_slice = if upper.nil?
                          chargeable_income - lower
                        else
                          [chargeable_income, upper].min - lower
                        end

        next if taxable_slice <= 0

        tax = taxable_slice * band.rate.to_d
        total_tax += tax

        lines << {
          band_order: band.band_order,
          from: lower,
          to: upper,
          rate: band.rate,
          taxable_amount: round(taxable_slice),
          tax: round(tax)
        }
      end

      # Disability tax credit remains K600/month for 2026.
      credit = disabled? ? BigDecimal("600") : BigDecimal("0")
      total_tax = [total_tax - credit, BigDecimal("0")].max

      [round(total_tax), lines]
    end

    def disabled?
      @employee.respond_to?(:disabled?) && @employee.disabled?
    end

    def build_trace(**values)
      {
        as_of: @as_of,
        deduction_order: "napsa_before_paye; nhima_after_paye",
        gross_pay: values[:gross_pay],
        basic_salary: values[:basic_salary],
        napsa_insurable_earnings: values[:napsa_base],
        napsa_ceiling: values[:napsa_ceiling],
        napsa_employee: values[:napsa_employee],
        napsa_employer: values[:napsa_employer],
        chargeable_income: values[:chargeable_income],
        paye_lines: values[:paye_lines],
        paye: values[:paye],
        nhima_employee: values[:nhima_employee],
        nhima_employer: values[:nhima_employer],
        sdl_employer: values[:sdl_employer],
        net_pay: values[:net_pay]
      }
    end

    def money(value)
      value.to_d
    end

    def round(value)
      value.to_d.round(2, BigDecimal::ROUND_HALF_UP)
    end
  end
end