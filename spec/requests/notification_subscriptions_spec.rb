require 'rails_helper'

RSpec.describe "room notification subscriptions", type: :request do
  let(:room) { Room.create! }
  let(:client_id) { 'client-123' }
  let(:key) { room.secret_key }
  let(:subscription_payload) do
    {
      subscription: {
        endpoint: 'https://example.com/push/123',
        client_id: client_id,
        keys: {
          p256dh: 'p256dh-key',
          auth: 'auth-key'
        }
      }
    }
  end

  describe "POST /rooms/:room_id/notification_subscription" do
    it "creates a subscription with the correct key" do
      expect {
        post room_notification_subscription_path(room, key: key), params: subscription_payload, as: :json
      }.to change { room.notification_subscriptions.count }.by(1)

      expect(response).to have_http_status(:created)
      expect(room.notification_subscriptions.last.client_identifier).to eq(client_id)
    end

    it "creates a subscription when the key is stored in the cookie" do
      cookies[:key] = "#{room.id}:#{key}"

      expect {
        post room_notification_subscription_path(room), params: subscription_payload, as: :json
      }.to change { room.notification_subscriptions.count }.by(1)

      expect(response).to have_http_status(:created)
    end

    it "rejects missing keys" do
      post room_notification_subscription_path(room), params: subscription_payload, as: :json
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "DELETE /rooms/:room_id/notification_subscription" do
    let!(:subscription) { room.notification_subscriptions.create!(endpoint: 'https://example.com/push/123', p256dh_key: 'pkey', auth_key: 'akey') }

    it "removes a subscription when the key matches" do
      expect {
        delete room_notification_subscription_path(room, key: key), params: subscription_payload, as: :json
      }.to change { room.notification_subscriptions.count }.by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "removes a subscription when the key is stored in the cookie" do
      cookies[:key] = "#{room.id}:#{key}"

      expect {
        delete room_notification_subscription_path(room), params: subscription_payload, as: :json
      }.to change { room.notification_subscriptions.count }.by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it "does nothing when the key is wrong" do
      expect {
        delete room_notification_subscription_path(room, key: 'deadbeef'), params: subscription_payload, as: :json
      }.not_to change { room.notification_subscriptions.count }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "PATCH /rooms/:room_id/notification_subscription/focus" do
    let!(:subscription) do
      room.notification_subscriptions.create!(
        endpoint: 'https://example.com/push/123',
        p256dh_key: 'key',
        auth_key: 'auth',
        client_identifier: 'client-focus',
        focused: false
      )
    end

    it "updates focus state when identifiers match" do
      patch focus_room_notification_subscription_path(room, key: key), params: {
        focus: {
          client_id: 'client-focus',
          focused: true
        }
      }

      expect(response).to have_http_status(:no_content)
      expect(subscription.reload.focused).to be(true)
    end

    it "returns not found for unknown client ids" do
      patch focus_room_notification_subscription_path(room, key: key), params: {
        focus: {
          client_id: 'missing',
          focused: true
        }
      }

      expect(response).to have_http_status(:not_found)
    end

    it "updates focus state when the key is stored in the cookie" do
      cookies[:key] = "#{room.id}:#{key}"

      patch focus_room_notification_subscription_path(room), params: {
        focus: {
          client_id: 'client-focus',
          focused: true
        }
      }

      expect(response).to have_http_status(:no_content)
      expect(subscription.reload.focused).to be(true)
    end
  end
end
