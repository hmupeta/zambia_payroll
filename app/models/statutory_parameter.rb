class StatutoryParameter < ApplicationRecord
  include Apartment::Model
  pin_tenant

  validates :code, presence: true
  validates :value, presence: true, numericality: true
  validates :effective_from, presence: true
  validate  :effective_range

  # Returns the parameter in effect for `code` on `as_of`.
  # Never returns more than one row: the effective_to of the previous
  # parameter must match the effective_from of the next.
  def self.current(code, as_of: Date.current)
    where(code: code)
      .where('effective_from <= ?', as_of)
      .where('effective_to IS NULL OR effective_to >= ?', as_of)
      .order(effective_from: :desc)
      .first
  end

  private

  def effective_range
    return if effective_to.nil? || effective_from.nil?
    if effective_to < effective_from
      errors.add(:effective_to, 'must be on or after effective_from')
    end
  end
end