class PayeBand < ApplicationRecord
  include Apartment::Model
  pin_tenant

  validates :band_order,    presence: true, numericality: { only_integer: true, greater_than: 0 }
  validates :lower_bound,   presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :rate,          presence: true, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 1 }
  validates :effective_from, presence: true

  validate :upper_bound_above_lower

  # All bands in effect on `as_of`, ordered by band_order.
  def self.for(as_of: Date.current)
    where('effective_from <= ?', as_of)
      .where('effective_to IS NULL OR effective_to >= ?', as_of)
      .order(:band_order)
  end

  private

  def upper_bound_above_lower
    return if upper_bound.nil? || lower_bound.nil?
    if upper_bound <= lower_bound
      errors.add(:upper_bound, 'must be greater than lower_bound')
    end
  end
end