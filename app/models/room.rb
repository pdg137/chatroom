class Room < ApplicationRecord
  has_many :chat_lines, dependent: :destroy

  validates :log, presence: true
end
