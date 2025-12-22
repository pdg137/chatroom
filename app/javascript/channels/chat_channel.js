import consumer from "channels/consumer"

export class ChatChannel {
    constructor(room, secretKey) {
        this.channel = consumer.subscriptions.create(
            {channel: "ChatChannel", room: room, secret_key: secretKey },
            {
                connected() { },
                disconnected() { },
                received(message) {
                    if(this.listener) {
                        this.listener(message)
                    }
                }
            }
        )
    }

    say(message, clientId) {
        return this.channel.perform('say', {message: message, client_id: clientId})
    }

    setListener(callback) {
        this.channel.listener = callback
    }
}
