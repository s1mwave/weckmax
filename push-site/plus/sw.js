const VAPID_PUBLIC_KEY =
  'BAlrEY3NvC8TgHWYfNRY3LZOtrPh8fVtz5eSNqMtN-UNI75jrLjBIAFXqrk87V9FNMVkMqgDtRXlyzvvErmj-8Q';

const SHELL_CACHE = 'weckmaxplus-push-shell-v1';
const SHELL = ['./', 'app.js', '../styles.css', 'manifest.webmanifest', 'icons/icon-192.png'];

const FALLBACK = {
  title: 'WeckMax+',
  body: 'Новое сообщение',
  url: '/',
};

function urlBase64ToUint8Array(base64) {
  const padded = base64 + '='.repeat((4 - (base64.length % 4)) % 4);
  const normalized = padded.replace(/-/g, '+').replace(/_/g, '/');
  const raw = atob(normalized);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
  return out;
}

self.addEventListener('install', (event) => {
  event.waitUntil(caches.open(SHELL_CACHE).then((c) => c.addAll(SHELL)).catch(() => {}));
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches
      .keys()
      .then((keys) => Promise.all(keys.filter((k) => k.startsWith('weckmaxplus-push-') && k !== SHELL_CACHE).map((k) => caches.delete(k))))
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET' || new URL(request.url).origin !== self.location.origin) return;
  event.respondWith(
    fetch(request)
      .then((response) => {
        const copy = response.clone();
        caches.open(SHELL_CACHE).then((c) => c.put(request, copy)).catch(() => {});
        return response;
      })
      .catch(() => caches.match(request).then((hit) => hit || caches.match('./'))),
  );
});

function parsePayload(data) {
  if (!data) return { ...FALLBACK };
  try {
    return { ...FALLBACK, ...data.json() };
  } catch {
    return { ...FALLBACK, body: data.text() || FALLBACK.body };
  }
}

function routeOf(pathname) {
  const call = pathname.match(/^\/inbound-call\/([^/]+)\/([^/]+)$/);
  if (call?.[1]) return { callerId: call[1] };

  const chat = pathname.match(/^\/messages\/c([^/]+)$/);
  if (chat?.[1]) return { chatId: `-${chat[1]}` };

  const user = pathname.match(/^\/messages\/([^/]+)$/);
  if (user?.[1]) return { userId: user[1] };

  return null;
}

function appLink(url) {
  let pathname = '/';
  try {
    pathname = new URL(url, self.location.origin).pathname;
  } catch {}
  const route = routeOf(pathname);
  if (!route) return 'weckmaxplus://open';
  return `weckmaxplus://open?${new URLSearchParams(route)}`;
}

function openPage(target) {
  return new URL(`open.html?to=${encodeURIComponent(target)}`, self.registration.scope).href;
}

self.addEventListener('push', (event) => {
  const payload = parsePayload(event.data);
  event.waitUntil(
    self.registration.showNotification(payload.title, {
      body: payload.body,
      icon: 'icons/icon-192.png',
      badge: 'icons/icon-192.png',
      tag: payload.url,
      data: { url: payload.url },
    }),
  );
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const target = appLink(event.notification.data?.url || '/');
  event.waitUntil(
    self.clients
      .openWindow(target)
      .then((client) => client || self.clients.openWindow(openPage(target)))
      .catch(() => self.clients.openWindow(openPage(target))),
  );
});

self.addEventListener('pushsubscriptionchange', (event) => {
  event.waitUntil(
    self.registration.pushManager
      .subscribe({ userVisibleOnly: true, applicationServerKey: urlBase64ToUint8Array(VAPID_PUBLIC_KEY) })
      .then(async () => {
        const clients = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
        for (const client of clients) client.postMessage({ type: 'subscription-changed' });
        return self.registration.showNotification('WeckMax+', {
          body: 'Подписка обновилась. Откройте WeckMax+ Уведомления и свяжите заново.',
          icon: 'icons/icon-192.png',
          data: { url: '/' },
        });
      }),
  );
});
