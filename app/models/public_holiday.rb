class PublicHoliday < ApplicationRecord
  # Shared across tenants — pinned to public schema like StatutoryParameter.
  include Apartment::Model
  pin_tenant

  validates :country_code, presence: true, length: { is: 2 }
  validates :holiday_date, presence: true
  validates :name, presence: true
  validates :holiday_date, uniqueness: { scope: :country_code }

  scope :between, ->(start_date, end_date) { where(holiday_date: start_date..end_date) }
  scope :for_country, ->(code = "ZM") { where(country_code: code) }
end
