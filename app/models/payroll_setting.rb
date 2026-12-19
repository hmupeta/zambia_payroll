class PayrollSetting < ApplicationRecord
  GL_KEYS = %w[
    salary_expense napsa_employer_expense nhima_employer_expense sdl_expense wcfcb_expense
    napsa_payable paye_payable nhima_payable sdl_payable wcfcb_payable net_pay_clearing
  ].freeze

  GL_DEFAULTS = {
    "salary_expense"         => "6000",
    "napsa_employer_expense" => "6010",
    "nhima_employer_expense" => "6020",
    "sdl_expense"            => "6030",
    "wcfcb_expense"          => "6040",
    "napsa_payable"          => "2100",
    "paye_payable"           => "2200",
    "nhima_payable"          => "2110",
    "sdl_payable"            => "2210",
    "wcfcb_payable"          => "2220",
    "net_pay_clearing"       => "2300"
  }.freeze

  validates :default_cutoff_day, numericality: { only_integer: true, in: 1..28 }
  validates :default_payment_day, numericality: { only_integer: true, in: 1..28 }
  validates :currency, presence: true
  validates :standard_working_hours_per_day, numericality: { greater_than: 0 }
  validates :working_days_per_month, numericality: { only_integer: true, greater_than: 0 }
  validates :overtime_multiplier, numericality: { greater_than_or_equal_to: 1 }
  validates :bank_change_cooling_days, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def self.current
    first || create!(
      default_cutoff_day: 25,
      default_payment_day: 28,
      currency: "ZMW",
      require_maker_checker: true,
      gl_mappings: {}
    )
  end

  def gl_map
    GL_DEFAULTS.merge((gl_mappings || {}).to_h)
  end
end
