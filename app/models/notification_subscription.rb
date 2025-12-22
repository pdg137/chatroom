class NotificationSubscription < ApplicationRecord
  belongs_to :room

  validates :endpoint, :p256dh_key, :auth_key, presence: true
  validates :endpoint, uniqueness: true

  scope :for_room, ->(room) { where(room: room) }

  def deliver_chat_line(chat_line)
    return unless NotificationSubscription.push_available?

    payload = {
      title: "New chat in Room #{room.id}",
      body: chat_line.message,
      url: NotificationSubscription.room_url(room)
    }.to_json

    WebPush.payload_send(
      message: payload,
      endpoint: endpoint,
      p256dh: p256dh_key,
      auth: auth_key,
      vapid: NotificationSubscription.vapid_config
    )
  rescue WebPush::InvalidSubscription, WebPush::ExpiredSubscription
    destroy
  rescue WebPush::ResponseError => e
    destroy if e.status == 410
  rescue StandardError => e
    Rails.logger&.warn("Webpush delivery failed: #{e.class}: #{e.message}")
  end

  def self.push_available?
    defined?(WebPush) && vapid_config[:public_key].present? && vapid_config[:private_key].present?
  end

  def self.vapid_config
    Rails.application.config.x.webpush || {}
  end

  def self.room_url(room)
    Rails.application.routes.url_helpers.room_url(
      room,
      { key: room.secret_key }.merge(default_url_options)
    )
  end

  def self.default_url_options
    Rails.application.routes.default_url_options.presence ||
      Rails.application.config.action_mailer.default_url_options.presence ||
      { host: "localhost", port: 3000 }
  end
end
