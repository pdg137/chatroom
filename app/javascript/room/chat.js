import * as Channels from "channels"

const chatElement = $("#chat")
const room = chatElement.data("room")
const secretKey = chatElement.data("roomSecret")
const subscriptionUrl = chatElement.data("subscriptionUrl")
const vapidPublicKey = chatElement.data("vapidKey")
const chat_channel = new Channels.ChatChannel(room, secretKey)
const chatOutput = $("#chat_output")
const subscribeButton = $("#chat_subscribe")
const unsubscribeButton = $("#chat_unsubscribe")
const notificationStatus = $("#chat_notification_status")

const COOKIE_MAX_AGE = 60 * 60 * 24 * 365 // 1 year
const pushSupported = !!(window.Notification && 'serviceWorker' in navigator && 'PushManager' in window && vapidPublicKey && subscriptionUrl)
let serviceWorkerRegistration = null

function normalizeMessage(data) {
    if (typeof data === "object" && data !== null) {
        return {
            chat: data.chat || "",
            cookie: data.cookie || null
        }
    }
    return { chat: data || "", cookie: null }
}

function appendToChatBox(text) {
    if (text) {
        const currentValue = chatOutput.val() || ""
        chatOutput.val(currentValue + text + "\r\n")
        chatOutput.scrollTop(chatOutput[0].scrollHeight)
    }
}

function setCookie(name, value) {
    if (!name || value === undefined || value === null) {
        return
    }
    document.cookie = `${name}=${encodeURIComponent(value)}; path=/; max-age=${COOKIE_MAX_AGE}`
}

chat_channel.setListener(function(data) {
    const message = normalizeMessage(data)
    appendToChatBox(message.chat)
    if (message.cookie) {
        setCookie(message.cookie.name, message.cookie.value)
    }
})

function say_click() {
    const input = $("#chat_input")
    const message = input.val()
    if(!chat_channel.say(message))
    {
        alert("failed to send message")
        return
    }
    input.val("")
    input.focus()
}

$("#chat_say").click(say_click)
$("#chat_input").keypress(function (e) {
    if (e.which == 13) {
        say_click()
        return false
    }
})

$("#chat_input").focus()

if (pushSupported) {
    initializeNotifications().catch(function() {
        disableNotificationButtons("Notifications unavailable.")
    })
} else {
    disableNotificationButtons("Notifications unsupported.")
}

function disableNotificationButtons(message) {
    if (subscribeButton.length) {
        subscribeButton.prop("disabled", true)
    }
    if (unsubscribeButton.length) {
        unsubscribeButton.prop("disabled", true)
    }
    setNotificationStatus(message)
}

function setNotificationStatus(message) {
    if (notificationStatus && notificationStatus.length) {
        notificationStatus.text(message || "")
    }
}

async function initializeNotifications() {
    if (!subscribeButton.length || !unsubscribeButton.length) {
        return
    }

    serviceWorkerRegistration = await navigator.serviceWorker.register('/service-worker.js')
    const subscription = await serviceWorkerRegistration.pushManager.getSubscription()

    updateNotificationButtons(!!subscription)
    subscribeButton.on("click", () => {
        subscribeButton.prop("disabled", true)
        subscribeToNotifications().catch((error) => {
            console.error("Failed to subscribe to notifications", error)
            setNotificationStatus("Unable to subscribe.")
            updateNotificationButtons(false)
        })
    })

    unsubscribeButton.on("click", () => {
        unsubscribeButton.prop("disabled", true)
        unsubscribeFromNotifications().catch((error) => {
            console.error("Failed to unsubscribe from notifications", error)
            setNotificationStatus("Unable to unsubscribe.")
            updateNotificationButtons(true)
        })
    })
}

function updateNotificationButtons(isSubscribed) {
    if (!subscribeButton.length || !unsubscribeButton.length) {
        return
    }
    subscribeButton.prop("disabled", isSubscribed)
    unsubscribeButton.prop("disabled", !isSubscribed)
}

async function subscribeToNotifications() {
    if (!serviceWorkerRegistration) {
        throw new Error("Service worker unavailable")
    }

    const permission = await Notification.requestPermission()
    if (permission !== "granted") {
        setNotificationStatus("Notifications blocked.")
        updateNotificationButtons(false)
        return
    }

    const subscription = await serviceWorkerRegistration.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey: urlBase64ToUint8Array(vapidPublicKey)
    })

    await sendSubscriptionToServer(subscription, "POST")
    updateNotificationButtons(true)
    setNotificationStatus("Notifications enabled.")
}

async function unsubscribeFromNotifications() {
    if (!serviceWorkerRegistration) {
        throw new Error("Service worker unavailable")
    }

    const subscription = await serviceWorkerRegistration.pushManager.getSubscription()
    if (!subscription) {
        updateNotificationButtons(false)
        setNotificationStatus("Notifications disabled.")
        return
    }

    await sendSubscriptionToServer(subscription, "DELETE")
    await subscription.unsubscribe()
    updateNotificationButtons(false)
    setNotificationStatus("Notifications disabled.")
}

async function sendSubscriptionToServer(subscription, method) {
    if (!subscriptionUrl) {
        return
    }

    const response = await fetch(subscriptionUrl, {
        method: method,
        headers: {
            "Content-Type": "application/json",
            "X-CSRF-Token": getCsrfToken()
        },
        body: JSON.stringify({ subscription: subscription.toJSON() })
    })

    if (!response.ok && !(response.status === 204 && method === "DELETE")) {
        throw new Error("Server rejected subscription request")
    }
}

function getCsrfToken() {
    const tokenTag = document.querySelector("meta[name='csrf-token']")
    return tokenTag ? tokenTag.content : ""
}

function urlBase64ToUint8Array(base64String) {
    const padding = "=".repeat((4 - base64String.length % 4) % 4)
    const base64 = (base64String + padding).replace(/-/g, "+").replace(/_/g, "/")
    const rawData = window.atob(base64)
    const outputArray = new Uint8Array(rawData.length)

    for (let i = 0; i < rawData.length; ++i) {
        outputArray[i] = rawData.charCodeAt(i)
    }
    return outputArray
}
