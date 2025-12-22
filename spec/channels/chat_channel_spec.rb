require 'rails_helper'

describe ChatChannel, type: :channel, connection: ApplicationCable::Connection do
  self._connection_class = ApplicationCable::Connection

  let(:websocket) { instance_double(ActionCable::Connection::WebSocket, transmit: nil) }
  let(:room_record) { Room.create!(secret_key: 'feedface') }
  let(:room_secret) { room_record.secret_key }
  let(:room_secret) { room_record.secret_key }

  before do
    connect
    connection.instance_variable_set(:@server, ActionCable.server)
    connection.instance_variable_set(:@coder, ActiveSupport::JSON)
    connection.instance_variable_set(:@websocket, websocket)
  end

  let(:room_identifier) { "room-#{room_record.id}" }

  it 'rejects subscriptions with an invalid secret key' do
    expect {
      subscribe room: room_identifier, secret_key: 'deadbeef'
    }.to raise_error(ActionCable::Connection::Authorization::UnauthorizedError)
  end

  it 'streams from the room, broadcasts a connect message, and sends the motd with status' do
    allow(connection).to receive(:transmit)

    expect {
      subscribe room: room_identifier, secret_key: room_secret
    }.to have_broadcasted_to(room_identifier).with(chat: 'Someone connected.')

    expect(subscription).to have_stream_from(room_identifier)

    expect(connection).to have_received(:transmit).with(
      identifier: subscription.instance_variable_get(:@identifier),
      message: { chat: ChatChannel::MOTD }
    )
  end

  it 'sends existing chat lines to a new subscriber before broadcasting their join' do
    room_record.chat_lines.create!(message: 'Earlier message')
    room_record.chat_lines.create!(message: 'Another line')
    allow(connection).to receive(:transmit)

    subscribe room: room_identifier, secret_key: room_secret

    identifier = subscription.instance_variable_get(:@identifier)

    expect(connection).to have_received(:transmit).with(
      identifier: identifier,
      message: { chat: 'Earlier message' }
    ).ordered

    expect(connection).to have_received(:transmit).with(
      identifier: identifier,
      message: { chat: 'Another line' }
    ).ordered

    expect(connection).to have_received(:transmit).with(
      identifier: identifier,
      message: { chat: ChatChannel::MOTD }
    )
  end

  it 'broadcasts connect and disconnect messages without persisting them' do
    expect {
      subscribe room: room_identifier, secret_key: room_secret
    }.to have_broadcasted_to(room_identifier).with(chat: 'Someone connected.')

    expect {
      unsubscribe
    }.to have_broadcasted_to(room_identifier).with(chat: 'Someone disconnected.')

    expect {
      subscribe room: room_identifier, secret_key: room_secret
      unsubscribe
    }.not_to change { room_record.reload.chat_lines.count }
  end

  it 'silences logging for system broadcasts' do
    logger = ActionCable.server.logger
    allow(logger).to receive(:silence).and_call_original

    subscribe room: room_identifier, secret_key: room_secret
    unsubscribe

    expect(logger).to have_received(:silence).at_least(:once)
  end

  it 'passes sender client id to notification delivery service' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:nickname).and_return('Angela')
    allow(NotificationSubscription).to receive(:deliver_for_room)

    perform :say, message: 'Hello everyone', client_id: 'client-123'

    expect(NotificationSubscription).to have_received(:deliver_for_room).with(
      room_record,
      kind_of(ChatLine),
      sender_client_id: 'client-123'
    )
  end

  it 'broadcasts messages' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:nickname) { 'Angela' }

    expect {
      perform :say, message: 'Hello everyone'
    }.to have_broadcasted_to(room_identifier).with(chat: 'Angela said: Hello everyone')
  end

  it 'persists each broadcast message' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:nickname) { 'Angela' }

    expect {
      perform :say, message: 'Hello everyone'
    }.to change { room_record.reload.chat_lines.count }.by(1)

    expect(room_record.chat_lines.last.message).to eq('Angela said: Hello everyone')
  end

  it 'changes nickname with /nick and uses it for subsequent messages' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:transmit)
    expect {
      perform :say, message: '/nick Alice'
    }.to have_broadcasted_to(room_identifier).with(chat: 'Someone set nickname to Alice.')
    expect(subscription.connection).to have_received(:transmit).with(
      identifier: subscription.instance_variable_get(:@identifier),
      message: {
        cookie: {
          name: ApplicationCable::Connection::NICKNAME_COOKIE,
          value: 'Alice'
        }
      }
    )
    expect {
      perform :say, message: 'Hi there'
    }.to have_broadcasted_to(room_identifier).with(chat: 'Alice said: Hi there')
  end

  it 'shows help text for /help' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:transmit)

    perform :say, message: '/help'

    expect(subscription.connection).to have_received(:transmit).with(
      identifier: subscription.instance_variable_get(:@identifier),
      message: { chat: ChatChannel::HELP_TEXT }
    )
  end

  it 'allows nicknames with digits' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:transmit)

    perform :say, message: 'Howdy'
    expect(subscription.connection).to have_received(:transmit).with(
      identifier: subscription.instance_variable_get(:@identifier),
      message: { chat: 'First please set a nickname with /nick.' }
    )

    expect {
      perform :say, message: '/nick Alice123'
    }.to have_broadcasted_to(room_identifier).with(chat: 'Someone set nickname to Alice123.')

    expect {
      perform :say, message: 'Howdy'
    }.to have_broadcasted_to(room_identifier).with(chat: 'Alice123 said: Howdy')
  end

  it 'rejects nicknames containing underscores' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:transmit)

    expect {
      perform :say, message: '/nick Alice_123'
    }.not_to have_broadcasted_to(room_identifier)

    expect(subscription.connection).to have_received(:transmit).with(
      identifier: subscription.instance_variable_get(:@identifier),
      message: { chat: 'Invalid nickname: Alice_123' }
    )
  end

  it 'rejects nicknames containing spaces' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:transmit)

    expect {
      perform :say, message: '/nick New Name'
    }.not_to have_broadcasted_to(room_identifier)

    expect(subscription.connection).to have_received(:transmit).with(
      identifier: subscription.instance_variable_get(:@identifier),
      message: { chat: 'Invalid nickname: New Name' }
    )

    perform :say, message: 'Hello again'

    expect(subscription.connection).to have_received(:transmit).with(
      identifier: subscription.instance_variable_get(:@identifier),
      message: { chat: 'First please set a nickname with /nick.' }
    )
  end

  it 'gives an error for unknown commands' do
    subscribe room: room_identifier, secret_key: room_secret
    allow(subscription.connection).to receive(:transmit)

    expect {
      perform :say, message: '/dance party'
    }.not_to have_broadcasted_to(room_identifier)

    expect(subscription.connection).to have_received(:transmit).with(
      identifier: subscription.instance_variable_get(:@identifier),
      message: { chat: 'Unknown command: /dance' }
    )
  end

  it 'allows subscription using the cookie-stored secret key' do
    cookies[:key] = "#{room_record.id}:#{room_secret}"

    subscribe room: room_identifier

    expect(subscription).to have_stream_from(room_identifier)
  end
end
