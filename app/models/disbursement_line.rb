class DisbursementLine < ApplicationRecord
  STATUSES = %w[pending submitted paid failed returned].freeze

  belongs_to :disbursement_batch
  belongs_to :payslip

  validates :beneficiary_name, presence: true
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :reference, presence: true, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
end
