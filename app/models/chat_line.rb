class ChatLine < ApplicationRecord
  belongs_to :room

  validates :message, presence: true
end
