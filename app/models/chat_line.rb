class ChatLine < ApplicationRecord
  belongs_to :room

  validates :message, presence: true

  after_commit :notify_subscribers, on: :create

  private

  def notify_subscribers
    return unless NotificationSubscription.push_available?

    room.notification_subscriptions.find_each do |subscription|
      subscription.deliver_chat_line(self)
    end
  end
end
