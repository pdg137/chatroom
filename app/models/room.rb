class Room < ApplicationRecord
  validates :log, presence: true
end
