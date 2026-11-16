const originKey = 'tikita.organizer.demoApiOrigin';

export function isPagesDemo(hostname = globalThis.location?.hostname || '') {
  return hostname === 'github.io' || hostname.endsWith('.github.io');
}

export function normalizeDemoApiOrigin(value) {
  let url;
  try { url = new URL(String(value).trim()); }
  catch { throw new Error('Enter a valid HTTPS tunnel URL.'); }
  if (url.protocol !== 'https:' || !url.hostname || url.username || url.password || url.search || url.hash
      || (url.pathname !== '/' && url.pathname !== '/api/v1' && url.pathname !== '/api/v1/')) {
    throw new Error('Enter the public HTTPS tunnel URL without a path, query or password.');
  }
  return url.origin;
}

export function getDemoApiOrigin() {
  try {
    const value = sessionStorage.getItem(originKey);
    return value ? normalizeDemoApiOrigin(value) : null;
  } catch { return null; }
}

export function setDemoApiOrigin(value) {
  const origin = normalizeDemoApiOrigin(value);
  sessionStorage.setItem(originKey, origin);
  return origin;
}

export function clearDemoApiOrigin() { sessionStorage.removeItem(originKey); }

export function getApiBase() {
  if (isPagesDemo()) {
    const origin = getDemoApiOrigin();
    if (!origin) throw new Error('Enter the public HTTPS tunnel URL to connect the demo.');
    return `${origin}/api/v1`;
  }
  return globalThis.__TIKITA_API_BASE_URL__ || import.meta.env?.VITE_API_BASE_URL || '/api/v1';
}

export function resolveApiAssetUrl(value) {
  if (typeof value !== 'string' || !value.startsWith('/api/v1/')) return value;
  if (!isPagesDemo()) return value;
  const origin = getDemoApiOrigin();
  return origin ? `${origin}${value}` : '';
}
