class ChatChannel < ApplicationCable::Channel
  WORD_REGEX = /\A[A-Za-z]+\z/.freeze
  NICKNAME_REGEX = /\A[A-Za-z0-9]+\z/.freeze
  MOTD = 'Welcome to the chatroom! Type /help for help.'.freeze
  HELP_TEXT = <<~HELP.chomp.freeze
    Available commands:
    /nick NEWNAME - change your nickname (do this first!)
    /help - show this help

    Commands can be abbreviated like /n.

    Type a word to attempt to make/steal that word. Anything
    else will just be spoken in the chat.
  HELP

  def subscribed
    stream_from params[:room]
    broadcast "#{nickname} connected."
    send_motd
  end

  def unsubscribed
    broadcast "#{nickname} disconnected."
  end

  def say(data)
    message = data['message'].to_s
    stripped_message = message.strip

    if stripped_message.start_with?('/')
      handle_command(stripped_message)
      return
    end

    return if !require_nick

    if stripped_message.match?(WORD_REGEX) && room
      word = stripped_message.upcase
      if room.try_steal(word) && room.play_word(nickname, word)
        broadcast "#{nickname} made #{word}.", include_status_update: true
        return
      end
    end

    broadcast "#{nickname} said: #{stripped_message}"
  end

  def broadcast(line, include_status_update: false)
    message = { chat: line }
    message[:status] = look_state if include_status_update
    ActionCable.server.broadcast(params[:room], message)
  end

  private

  def look_state
    visible_line = if room.visible_letters.present?
                     "Visible letters: #{room.visible_letters.join(' ')}"
                   else
                     'Visible letters: (none)'
                   end

    word_lines = room.words.filter_map do |player, player_words|
      next if player_words.empty?
      "#{player}: #{player_words.join(' ')}"
    end
    word_lines = ['No words have been played yet.'] if word_lines.empty?

    ([visible_line] + word_lines).join("\n")
  end

  def room
    @room ||= find_room
  end

  def find_room
    params[:room] =~ /^room-(\d+)$/
    Room.find_by(id: $1.to_i)
  end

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
    connection.transmit identifier: @identifier, message: { chat: MOTD, status: look_state }
  end
end
