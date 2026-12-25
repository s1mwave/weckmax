const VAPID_PUBLIC_KEY =
  'BAlrEY3NvC8TgHWYfNRY3LZOtrPh8fVtz5eSNqMtN-UNI75jrLjBIAFXqrk87V9FNMVkMqgDtRXlyzvvErmj-8Q';

const LINKED_KEY = 'weckmaxplus_push_linked_endpoint';

const cards = {
  unsupported: document.getElementById('unsupported'),
  failed: document.getElementById('failed'),
  install: document.getElementById('install'),
  permission: document.getElementById('permission'),
  subscribe: document.getElementById('subscribe'),
  denied: document.getElementById('denied'),
  link: document.getElementById('link'),
  ready: document.getElementById('ready'),
};

function show(name) {
  for (const [key, el] of Object.entries(cards)) el.hidden = key !== name;
}

function urlBase64ToUint8Array(base64) {
  const padded = base64 + '='.repeat((4 - (base64.length % 4)) % 4);
  const normalized = padded.replace(/-/g, '+').replace(/_/g, '/');
  const raw = atob(normalized);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
  return out;
}

function isStandalone() {
  return (
    window.navigator.standalone === true ||
    window.matchMedia('(display-mode: standalone)').matches
  );
}

function hasServiceWorker() {
  return 'serviceWorker' in navigator;
}

function hasPushApi() {
  return 'PushManager' in window && 'Notification' in window;
}

function readLinked() {
  try {
    return localStorage.getItem(LINKED_KEY);
  } catch {
    return null;
  }
}

function writeLinked(endpoint) {
  try {
    localStorage.setItem(LINKED_KEY, endpoint);
  } catch {}
}

function buildDeepLink(subscription) {
  const json = subscription.toJSON();
  const params = new URLSearchParams({
    endpoint: json.endpoint,
    p256dh: json.keys.p256dh,
    auth: json.keys.auth,
  });
  return `weckmaxplus://webpush?${params}`;
}

let registration = null;
let subscription = null;

function withTimeout(promise, ms, label) {
  let timer;
  const guard = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error(`${label}: таймаут ${ms} мс`)), ms);
  });
  return Promise.race([promise, guard]).finally(() => clearTimeout(timer));
}

async function activeRegistration() {
  const existing = await navigator.serviceWorker.getRegistration();
  if (existing && existing.active) return existing;
  return withTimeout(navigator.serviceWorker.ready, 15000, 'service worker не активировался');
}

function createSubscription() {
  return withTimeout(
    registration.pushManager.subscribe({
      userVisibleOnly: true,
      applicationServerKey: urlBase64ToUint8Array(VAPID_PUBLIC_KEY),
    }),
    20000,
    'подписка не создалась',
  );
}

async function diagnostics() {
  const lines = [
    `standalone   : ${isStandalone()}`,
    `permission   : ${'Notification' in window ? Notification.permission : 'нет API'}`,
    `PushManager  : ${'PushManager' in window}`,
  ];
  try {
    const reg = await navigator.serviceWorker.getRegistration();
    lines.push(`registration : ${reg ? reg.scope : 'нет'}`);
    lines.push(
      `sw состояние : installing=${!!reg?.installing} waiting=${!!reg?.waiting} active=${!!reg?.active}`,
    );
  } catch (e) {
    lines.push(`registration : ошибка ${e}`);
  }
  lines.push(`controller   : ${navigator.serviceWorker?.controller ? 'есть' : 'нет'}`);

  try {
    const reg = await navigator.serviceWorker.getRegistration();
    const state = await reg?.pushManager?.permissionState({ userVisibleOnly: true });
    lines.push(`push-состояние: ${state ?? 'недоступно'}`);
  } catch (e) {
    lines.push(`push-состояние: ошибка ${e.name || e}`);
  }

  try {
    const q = await navigator.permissions.query({ name: 'notifications' });
    lines.push(`permissions API: ${q.state}`);
  } catch (e) {
    lines.push(`permissions API: недоступно`);
  }

  try {
    const reg = await navigator.serviceWorker.getRegistration();
    const existing = await reg?.pushManager?.getSubscription();
    lines.push(`подписка     : ${existing ? existing.endpoint.slice(0, 42) + '…' : 'нет'}`);
  } catch (e) {
    lines.push(`подписка     : ошибка ${e.name || e}`);
  }

  return lines.join('\n');
}

async function showError(error) {
  const detail = document.getElementById('error-detail');
  const info = await diagnostics();
  const name = error && error.name ? `${error.name}: ` : '';
  const message = error && error.message ? error.message : String(error);
  detail.textContent = `${name}${message}\n\n${info}`;
  show('failed');
}

async function safeRefresh() {
  try {
    await refresh();
  } catch (error) {
    await showError(error);
  }
}

async function refresh() {
  if (!hasServiceWorker()) return show('unsupported');
  if (!isStandalone()) return show('install');
  if (!hasPushApi()) return show('unsupported');

  if (Notification.permission === 'denied') return show('denied');
  if (Notification.permission !== 'granted') return show('permission');

  registration = await activeRegistration();
  subscription = await registration.pushManager.getSubscription();
  if (!subscription) return show('subscribe');

  if (readLinked() === subscription.endpoint) return show('ready');
  show('link');
}

document.getElementById('btn-permission').addEventListener('click', async () => {
  try {
    const result = await Notification.requestPermission();
    if (result !== 'granted') return show(result === 'denied' ? 'denied' : 'permission');
    await refresh();
  } catch (error) {
    await showError(error);
  }
});

document.getElementById('btn-retry').addEventListener('click', safeRefresh);

document.getElementById('btn-subscribe').addEventListener('click', () => {
  createSubscription()
    .then((created) => {
      subscription = created;
      return refresh();
    })
    .catch(showError);
});

document.getElementById('btn-link').addEventListener('click', () => {
  if (!subscription) return;
  writeLinked(subscription.endpoint);
  window.location.href = buildDeepLink(subscription);
  setTimeout(refresh, 1200);
});

document.getElementById('btn-copy').addEventListener('click', async () => {
  if (!subscription) return;
  const url = buildDeepLink(subscription);
  const preview = document.getElementById('link-preview');
  preview.textContent = url;
  preview.hidden = false;
  try {
    await navigator.clipboard.writeText(url);
  } catch {}
});

document.getElementById('btn-test').addEventListener('click', async () => {
  const reg = await navigator.serviceWorker.ready;
  await reg.showNotification('WeckMax+', {
    body: 'Тестовое уведомление. Пуши работают.',
    icon: 'icons/icon-192.png',
    badge: 'icons/icon-192.png',
    data: { url: '/' },
  });
});

document.getElementById('btn-relink').addEventListener('click', () => {
  writeLinked('');
  safeRefresh();
});

navigator.serviceWorker?.addEventListener('message', (event) => {
  if (event.data?.type === 'subscription-changed') {
    writeLinked('');
    safeRefresh();
  }
});

async function boot() {
  if (hasServiceWorker()) {
    try {
      await navigator.serviceWorker.register('sw.js');
    } catch (error) {
      return showError(error);
    }
  }
  await safeRefresh();
}

boot();
