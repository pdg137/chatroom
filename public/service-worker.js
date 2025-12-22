self.addEventListener("push", function(event) {
  const data = event.data ? event.data.json() : {};
  const title = data.title || "New chat message";
  const options = {
    body: data.body || "",
    tag: data.tag || "chatroom",
    data: data.url || "/"
  };

  event.waitUntil(
    clients.matchAll({ type: "window", includeUncontrolled: true }).then(function(clientList) {
      const targetUrl = options.data;
      const focusedClient = clientList.find(function(client) {
        return client.focused && (!targetUrl || client.url === targetUrl);
      });

      if (focusedClient) {
        return;
      }

      return self.registration.showNotification(title, options);
    })
  );
});

self.addEventListener("notificationclick", function(event) {
  event.notification.close();
  const targetUrl = event.notification.data;

  if (targetUrl) {
    event.waitUntil(
      clients.matchAll({ type: "window", includeUncontrolled: true }).then(function(clientList) {
        for (const client of clientList) {
          if (client.url === targetUrl && "focus" in client) {
            return client.focus();
          }
        }
        if (clients.openWindow) {
          return clients.openWindow(targetUrl);
        }
      })
    );
  }
});
