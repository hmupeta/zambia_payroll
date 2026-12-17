class PayrollSetting < ApplicationRecord
  validates :default_cutoff_day, numericality: { only_integer: true, in: 1..28 }
  validates :default_payment_day, numericality: { only_integer: true, in: 1..28 }
  validates :currency, presence: true

  # Always operates inside the currently active tenant schema.
  def self.current
    first || create!(
      default_cutoff_day: 25,
      default_payment_day: 28,
      currency: "ZMW",
      require_maker_checker: true
    )
  end
end
