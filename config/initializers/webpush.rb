begin
  require 'web-push'
rescue LoadError => e
  Rails.logger&.warn("web-push gem not available (#{e.message}), push notifications disabled") if defined?(Rails)
end

Rails.application.config.x.webpush = {
  subject: ENV.fetch('WEB_PUSH_VAPID_SUBJECT', 'mailto:admin@example.com'),
  public_key: ENV['WEB_PUSH_VAPID_PUBLIC_KEY'],
  private_key: ENV['WEB_PUSH_VAPID_PRIVATE_KEY']
}
