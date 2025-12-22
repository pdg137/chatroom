class ChatChannel < ApplicationCable::Channel
  NICKNAME_REGEX = /\A[A-Za-z0-9]+\z/.freeze
  MOTD = 'Welcome to the chatroom! Type /help for help.'.freeze
  HELP_TEXT = <<~HELP.chomp.freeze
    Available commands:
    /nick NEWNAME - change your nickname (do this first!)
    /help - show this help

    Commands can be abbreviated like /n.

    Type anything else to chat with everyone in the room.
  HELP

  def subscribed
    connection.reject_unauthorized_connection unless room

    stream_from room_stream
    send_history
    broadcast_system "#{nickname} connected."
    send_motd
  end

  def unsubscribed
    broadcast_system "#{nickname} disconnected."
  end

  def say(data)
    message = data['message'].to_s
    stripped_message = message.strip
    sender_client_id = data['client_id'].to_s.presence

    if stripped_message.start_with?('/')
      handle_command(stripped_message)
      return
    end

    return if !require_nick

    broadcast "#{nickname} said: #{stripped_message}", sender_client_id: sender_client_id
  end

  def broadcast(line, persist: true, sender_client_id: nil)
    chat_line = room.chat_lines.create!(message: line) if persist
    notify_subscribers(chat_line, sender_client_id) if chat_line
    ActionCable.server.broadcast(room_stream, { chat: line })
  end

  private

  def handle_command(line)
    command, args = line.to_s.split(/\s+/, 2)

    case command.downcase
    when '/nick', '/n'
      handle_nick_command(args)
    when '/help', '/h'
      handle_help_command
    else
      transmit_error("Unknown command: #{command}")
    end
  end

  def handle_nick_command(argument)
    desired_nickname = argument.to_s.strip
    if desired_nickname.match?(NICKNAME_REGEX)
      broadcast "#{nickname} set nickname to #{desired_nickname}."
      connection.nickname = desired_nickname
      transmit_cookie(ApplicationCable::Connection::NICKNAME_COOKIE, desired_nickname)
    else
      transmit_error("Invalid nickname: #{desired_nickname}")
    end
  end

  def handle_help_command
    connection.transmit identifier: @identifier, message: { chat: HELP_TEXT }
  end

  def transmit_error(message)
    connection.transmit identifier: @identifier, message: { chat: message }
  end

  def transmit_cookie(name, value)
    connection.transmit identifier: @identifier, message: { cookie: { name: name, value: value } }
  end

  def require_nick
    if nickname_unset?
      connection.transmit identifier: @identifier, message: { chat: 'First please set a nickname with /nick.' }
      false
    else
      true
    end
  end

  def nickname_unset?
    self.nickname == 'Someone'
  end

  def send_motd
    connection.transmit identifier: @identifier, message: { chat: MOTD }
  end

  def room
    @room ||= Room.find_by(id: room_id, secret_key: secret_key_param)
  end

  def room_id
    room_stream.split('-').last.to_i
  end

  def room_stream
    params[:room]
  end

  def secret_key_param
    param_key = params[:secret_key].to_s.downcase
    return param_key if param_key.match?(KeyCookie::SECRET_REGEX)

    KeyCookie.key_for(room_id, connection.room_secret_cookie).to_s
  end

  def send_history
    room.chat_lines.order(:created_at).each do |line|
      connection.transmit identifier: @identifier, message: { chat: line.message }
    end
  end

  def notify_subscribers(chat_line, sender_client_id)
    NotificationSubscription.deliver_for_room(room, chat_line, sender_client_id: sender_client_id)
  end

  def broadcast_system(message)
    ActionCable.server.logger.silence do
      ActionCable.server.broadcast(room_stream, { chat: message })
    end
  end
end
