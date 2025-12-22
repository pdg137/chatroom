class KeyCookie
  SECRET_REGEX = /\A[0-9a-f]{8}\z/.freeze

  def self.key_for(room_id, raw_cookie_value)
    return nil if raw_cookie_value.blank?

    raw_cookie_value.to_s.split(';').each do |entry|
      id_part, key = entry.strip.split(':', 2)
      next unless key && id_part.to_s == room_id.to_s
      sanitized = key.downcase
      return sanitized if sanitized.match?(SECRET_REGEX)
    end

    nil
  end
end
