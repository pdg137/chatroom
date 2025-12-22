require 'rails_helper'

feature 'push notifications' do
  let(:room) { Room.create! }

  scenario 'focused subscriptions do not receive notifications' do
    focused_subscription = room.notification_subscriptions.create!(
      endpoint: 'https://example.com/push/1',
      p256dh_key: 'key',
      auth_key: 'auth',
      client_identifier: 'client-123',
      focused: true
    )

    active_subscription = room.notification_subscriptions.create!(
      endpoint: 'https://example.com/push/2',
      p256dh_key: 'key2',
      auth_key: 'auth2',
      client_identifier: 'client-456',
      focused: false
    )

    chat_line = room.chat_lines.create!(message: 'Hello everyone')

    allow(NotificationSubscription).to receive(:push_available?).and_return(true)

    delivered = []
    allow_any_instance_of(NotificationSubscription).to receive(:deliver_chat_line) do |subscription, line|
      delivered << subscription.client_identifier
    end

    NotificationSubscription.deliver_for_room(room, chat_line, sender_client_id: nil)

    expect(delivered).to contain_exactly('client-456')
  end

end
