module Payroll
  class VarianceReport
    Line = Data.define(:employee_id, :employee_name, :current_net, :previous_net, :delta, :delta_pct, :flagged)

    def self.call(payroll_run, threshold_pct: 20.0)
      new(payroll_run, threshold_pct: threshold_pct).call
    end

    def initialize(payroll_run, threshold_pct:)
      @run = payroll_run
      @threshold = threshold_pct.to_f
    end

    def call
      prev = previous_run
      return [] if prev.nil?

      prev_map = prev.payslips.pluck(:employee_id, :net_pay).to_h
      lines = []

      @run.payslips.includes(:employee).find_each do |ps|
        prev_net = prev_map[ps.employee_id]
        current_net = ps.net_pay.to_d

        if prev_net.nil? || prev_net.to_d.zero?
          lines << Line.new(
            employee_id: ps.employee_id,
            employee_name: ps.employee_name,
            current_net: current_net,
            previous_net: nil,
            delta: current_net,
            delta_pct: nil,
            flagged: true
          )
        else
          delta = current_net - prev_net.to_d
          pct = (delta / prev_net.to_d * 100).round(2)
          lines << Line.new(
            employee_id: ps.employee_id,
            employee_name: ps.employee_name,
            current_net: current_net,
            previous_net: prev_net.to_d,
            delta: delta,
            delta_pct: pct,
            flagged: pct.abs >= @threshold
          )
        end
      end

      lines.sort_by { |l| -l.delta.to_d.abs }
    end

    private

    def previous_run
      PayrollRun.where(approved_or_locked_sql, status: %w[approved locked])
                .where("(period_year * 100 + period_month) < ?", @run.period_year * 100 + @run.period_month)
                .order(period_year: :desc, period_month: :desc)
                .first
    end

    def approved_or_locked_sql
      "status IN (:status)"
    end
  end
end
