import test from 'node:test';
import assert from 'node:assert/strict';
import { api, ApiError, clearSession, getSession, request, setSession } from '../src/shared/api/client.js';
import { boundedInteger, escapeHtml, localDateTime } from '../src/shared/lib/format.js';
import { posterSourceAttributes, safeImageUrl } from '../src/entities/event/ui.js';
import { fetchDemoPoster, mountDemoPosters } from '../src/entities/event/posters.js';
import { clearDemoApiOrigin, getDemoApiOrigin, isPagesDemo, normalizeDemoApiOrigin, setDemoApiOrigin } from '../src/shared/api/demo-config.js';

const entries = new Map();
globalThis.sessionStorage = {
  getItem: key => entries.get(key) ?? null,
  setItem: (key, value) => entries.set(key, value),
  removeItem: key => entries.delete(key)
};

test('organizer session and event request use the shared API', async () => {
  clearSession();
  setSession({ accessToken: 'access-1', refreshToken: 'refresh-1' });
  const calls = [];
  globalThis.fetch = async (url, options) => {
    calls.push({ url, options });
    return Response.json([{ id: 'event-1', title: 'Show' }]);
  };
  const events = await api.events();
  assert.equal(events[0].title, 'Show');
  assert.equal(calls[0].url, '/api/v1/organizer/events');
  assert.equal(calls[0].options.headers.Authorization, 'Bearer access-1');
  assert.equal(calls[0].options.headers['ngrok-skip-browser-warning'], undefined);
  assert.equal(getSession().refreshToken, 'refresh-1');
});

test('expired token refreshes once and retries the original write', async () => {
  setSession({ accessToken: 'expired', refreshToken: 'refresh-1' });
  const calls = [];
  globalThis.fetch = async (url, options) => {
    calls.push({ url, options });
    if (calls.length === 1) return Response.json({ code: 'UNAUTHORIZED' }, { status: 401 });
    if (url.endsWith('/auth/refresh')) return Response.json({ accessToken: 'fresh', refreshToken: 'refresh-2' });
    return Response.json({ id: 'event-2' });
  };
  const saved = await api.createEvent({ title: 'Night' });
  assert.equal(saved.id, 'event-2');
  assert.deepEqual(calls.map(call => call.url), ['/api/v1/organizer/events', '/api/v1/auth/refresh', '/api/v1/organizer/events']);
  assert.equal(calls[1].options.headers.Authorization, undefined);
  assert.equal(calls[2].options.headers.Authorization, 'Bearer fresh');
  assert.equal(calls[2].options.body, JSON.stringify({ title: 'Night' }));
});

test('API failures keep server status and message', async () => {
  clearSession();
  globalThis.fetch = async () => Response.json({ code: 'CAPACITY', message: 'Event is full.' }, { status: 409 });
  await assert.rejects(request('/bookings', { method: 'POST', body: { quantity: 2 } }), error => {
    assert.ok(error instanceof ApiError);
    assert.equal(error.status, 409);
    assert.equal(error.code, 'CAPACITY');
    assert.equal(error.message, 'Event is full.');
    return true;
  });
});

test('formatting and poster URLs reject invalid input', () => {
  assert.equal(boundedInteger('8', 1, 8), 8);
  assert.equal(boundedInteger('8.5', 1, 8), null);
  assert.equal(boundedInteger('9', 1, 8), null);
  assert.equal(escapeHtml('<img src="x">'), '&lt;img src=&quot;x&quot;&gt;');
  assert.equal(safeImageUrl('javascript:alert(1)'), '');
  assert.equal(safeImageUrl('/api/v1/posters/1'), '/api/v1/posters/1');
  assert.equal(localDateTime('invalid'), '');
});

test('Pages demo accepts only a public HTTPS tunnel origin', () => {
  assert.equal(isPagesDemo('timbuhtuk.github.io'), true);
  assert.equal(isPagesDemo('localhost'), false);
  assert.equal(normalizeDemoApiOrigin(' https://demo.example.com/api/v1/ '), 'https://demo.example.com');
  for (const value of ['http://demo.example.com', 'https://user:pass@demo.example.com', 'https://demo.example.com/other', 'https://demo.example.com/?token=x']) {
    assert.throws(() => normalizeDemoApiOrigin(value), /HTTPS tunnel URL/);
  }
});

test('Pages demo URL switches API and poster requests without a rebuild', async () => {
  const previousLocation = globalThis.location;
  globalThis.location = { hostname: 'timbuhtuk.github.io' };
  clearSession(); clearDemoApiOrigin();
  const calls = [];
  globalThis.fetch = async (url, options) => {
    calls.push({ url, options });
    if (url.endsWith('/auth/demo')) return Response.json({ accessToken: 'demo-token', refreshToken: 'demo-refresh', user: { role: 'ORGANIZER' } });
    return Response.json([]);
  };
  try {
    await assert.rejects(api.events(), /Enter the public HTTPS tunnel URL/);
    setDemoApiOrigin('https://first.example.com/');
    const session = await api.demoLogin();
    assert.equal(session.user.role, 'ORGANIZER');
    assert.equal(calls[0].url, 'https://first.example.com/api/v1/auth/demo');
    assert.equal(calls[0].options.method, 'POST');
    assert.equal(calls[0].options.body, undefined);
    assert.equal(calls[0].options.headers['ngrok-skip-browser-warning'], 'true');
    setSession(session);
    setDemoApiOrigin('https://second.example.com');
    await api.events();
    assert.equal(calls[1].url, 'https://second.example.com/api/v1/organizer/events');
    assert.equal(calls[1].options.headers.Authorization, 'Bearer demo-token');
    assert.equal(calls[1].options.headers['ngrok-skip-browser-warning'], 'true');
    assert.equal(getDemoApiOrigin(), 'https://second.example.com');
    assert.equal(safeImageUrl('/api/v1/events/1/poster'), 'https://second.example.com/api/v1/events/1/poster');
  } finally {
    clearSession(); clearDemoApiOrigin(); globalThis.location = previousLocation;
  }
});

test('Pages posters use a header-bearing fetch and release their Blob URL', async () => {
  const previousLocation = globalThis.location;
  const previousObserver = globalThis.MutationObserver;
  const createObjectURL = URL.createObjectURL;
  const revokeObjectURL = URL.revokeObjectURL;
  globalThis.location = { hostname: 'timbuhtuk.github.io' };
  setDemoApiOrigin('https://poster.example.com');
  const posterUrl = 'https://poster.example.com/api/v1/events/show/poster';
  const image = { dataset: { demoPoster: posterUrl }, src: '', alt: '' };
  const root = { contains: item => item === image, querySelectorAll: () => [image] };
  let observer;
  globalThis.MutationObserver = class {
    constructor(callback) { this.callback = callback; observer = this; }
    observe() { }
    disconnect() { this.disconnected = true; }
  };
  const calls = [];
  globalThis.fetch = async (url, options) => {
    calls.push({ url, options });
    return new Response(new Blob(['png'], { type: 'image/png' }), { headers: { 'Content-Type': 'image/png' } });
  };
  const revoked = [];
  URL.createObjectURL = () => 'blob:poster-1';
  URL.revokeObjectURL = url => revoked.push(url);
  try {
    assert.equal(posterSourceAttributes('/api/v1/events/show/poster'), `data-demo-poster="${posterUrl}"`);
    const mount = mountDemoPosters(root);
    await mount.ready;
    assert.equal(calls[0].url, posterUrl);
    assert.equal(calls[0].options.headers['ngrok-skip-browser-warning'], 'true');
    assert.equal(image.src, 'blob:poster-1');
    mount.dispose();
    assert.deepEqual(revoked, ['blob:poster-1']);
    assert.equal(observer.disconnected, true);
    globalThis.fetch = async () => new Response('<html>ngrok warning</html>', { headers: { 'Content-Type': 'text/html' } });
    await assert.rejects(fetchDemoPoster(posterUrl), /Could not load the event poster/);
  } finally {
    clearDemoApiOrigin();
    globalThis.location = previousLocation;
    globalThis.MutationObserver = previousObserver;
    URL.createObjectURL = createObjectURL;
    URL.revokeObjectURL = revokeObjectURL;
  }
});
