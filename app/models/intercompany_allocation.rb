class IntercompanyAllocation < ApplicationRecord
  # Cross-schema record — pinned to public so reports can aggregate across tenants.
  include Apartment::Model
  pin_tenant

  BASES = %w[flat percentage headcount revenue].freeze

  validates :parent_tenant_id,     presence: true
  validates :subsidiary_tenant_id, presence: true
  validates :period_year,          presence: true, numericality: { only_integer: true }
  validates :period_month,         presence: true, numericality: { only_integer: true, in: 1..12 }
  validates :service_description,  presence: true
  validates :basis,                inclusion: { in: BASES }
  validates :amount,               presence: true, numericality: true
end
