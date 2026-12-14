class User < ApplicationRecord
  include Apartment::Model
  pin_tenant

  belongs_to :tenant
  has_secure_password

  ROLES = %w[admin hr payroll].freeze

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, inclusion: { in: ROLES }
end
