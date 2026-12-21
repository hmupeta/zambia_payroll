require "digest"

class ApiToken < ApplicationRecord
  belongs_to :employee

  attr_accessor :plaintext_token

  before_validation :generate_token, on: :create

  validates :name, presence: true
  validates :token_digest, presence: true, uniqueness: true

  scope :active, -> { where(revoked_at: nil).where("expires_at IS NULL OR expires_at > ?", Time.current) }

  def self.authenticate(token)
    return nil if token.blank?
    digest = Digest::SHA256.hexdigest(token.to_s)
    tok = active.find_by(token_digest: digest)
    tok.update_columns(last_used_at: Time.current) if tok
    tok
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  def expired?
    expires_at.present? && expires_at < Time.current
  end

  private

  def generate_token
    self.plaintext_token = "zak_#{SecureRandom.hex(24)}"
    self.token_digest = Digest::SHA256.hexdigest(plaintext_token)
    self.expires_at ||= 90.days.from_now
  end
end
