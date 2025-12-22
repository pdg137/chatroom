require 'securerandom'

class Room < ApplicationRecord
  has_many :chat_lines, dependent: :destroy
  has_many :notification_subscriptions, dependent: :destroy

  validates :log, presence: true
  validates :secret_key, presence: true, length: { is: 8 }, format: { with: /\A[0-9a-f]{8}\z/ }, uniqueness: true

  before_validation :ensure_secret_key

  private

  def ensure_secret_key
    return if secret_key.present? && secret_key.match?(/\A[0-9a-f]{8}\z/)

    self.secret_key = generate_unique_secret_key
  end

  def generate_unique_secret_key
    loop do
      candidate = SecureRandom.hex(4)
      break candidate unless Room.exists?(secret_key: candidate)
    end
  end
end
