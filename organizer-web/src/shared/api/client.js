import { getApiBase, isPagesDemo } from './demo-config.js';

const storageKey = 'tikita.organizer.session';

export class ApiError extends Error {
  constructor(status, code, message) {
    super(message || 'Request failed.');
    this.name = 'ApiError';
    this.status = status;
    this.code = code;
  }
}

export function getSession() {
  try {
    const session = JSON.parse(sessionStorage.getItem(storageKey));
    return session?.accessToken ? session : null;
  } catch { return null; }
}

export function setSession(session) {
  if (!session?.accessToken) return clearSession();
  sessionStorage.setItem(storageKey, JSON.stringify({
    accessToken: session.accessToken,
    refreshToken: session.refreshToken,
    expiresIn: session.expiresIn,
    user: session.user
  }));
}

export function clearSession() { sessionStorage.removeItem(storageKey); }

async function parseResponse(response, responseType) {
  if (response.ok) {
    if (responseType === 'blob') return response.blob();
    if (response.status === 204) return null;
    return response.json();
  }
  let error = {};
  try { error = await response.json(); } catch { }
  throw new ApiError(response.status, error.code, error.message || `Request failed (${response.status}).`);
}

export async function request(path, { method = 'GET', body, token, responseType = 'json', retry = true } = {}) {
  const session = getSession();
  const bearer = token === null ? null : (token || session?.accessToken);
  const headers = { Accept: responseType === 'blob' ? 'text/csv' : 'application/json' };
  if (isPagesDemo()) headers['ngrok-skip-browser-warning'] = 'true';
  if (bearer) headers.Authorization = `Bearer ${bearer}`;
  if (body != null && !(body instanceof FormData)) headers['Content-Type'] = 'application/json';
  const response = await fetch(`${getApiBase()}${path}`, {
    method,
    headers,
    body: body == null ? undefined : body instanceof FormData ? body : JSON.stringify(body)
  });
  if (response.status === 401 && retry && bearer && session?.refreshToken && path !== '/auth/refresh') {
    try {
      const refreshed = await request('/auth/refresh', { method: 'POST', body: { refreshToken: session.refreshToken }, token: null, retry: false });
      if (!refreshed?.accessToken) throw new Error('Session expired.');
      setSession(refreshed);
      return request(path, { method, body, responseType, retry: false });
    } catch { clearSession(); }
  }
  return parseResponse(response, responseType);
}

export const api = {
  demoLogin: () => request('/auth/demo', { method: 'POST', token: null }),
  login: (email, password) => request('/auth/login', { method: 'POST', body: { email, password }, token: null }),
  signup: (name, email, password) => request('/auth/signup', { method: 'POST', body: { name, email, password, role: 'ORGANIZER' }, token: null }),
  me: () => request('/me'),
  updateMe: body => request('/me', { method: 'PUT', body }),
  events: () => request('/organizer/events'),
  event: id => request(`/events/${encodeURIComponent(id)}`),
  createEvent: body => request('/organizer/events', { method: 'POST', body }),
  updateEvent: (id, body) => request(`/organizer/events/${encodeURIComponent(id)}`, { method: 'PUT', body }),
  uploadPoster: (id, file) => {
    const data = new FormData(); data.append('file', file);
    return request(`/organizer/events/${encodeURIComponent(id)}/poster`, { method: 'POST', body: data });
  },
  insights: id => request(`/organizer/events/${encodeURIComponent(id)}/insights`),
  bookings: id => request(`/organizer/events/${encodeURIComponent(id)}/bookings`),
  guestCsv: id => request(`/organizer/events/${encodeURIComponent(id)}/guests.csv`, { responseType: 'blob' }),
  checkIn: ticketCode => request('/organizer/check-ins', { method: 'POST', body: { ticketCode } }),
  doorSale: body => request('/organizer/door-sales', { method: 'POST', body })
};
