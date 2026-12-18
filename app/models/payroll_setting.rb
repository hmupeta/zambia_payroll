class PayrollSetting < ApplicationRecord
  validates :default_cutoff_day, numericality: { only_integer: true, in: 1..28 }
  validates :default_payment_day, numericality: { only_integer: true, in: 1..28 }
  validates :currency, presence: true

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
    {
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
    }.merge((gl_mappings || {}).to_h)
  end
end
