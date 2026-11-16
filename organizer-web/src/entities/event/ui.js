import { dateTime, escapeHtml, money } from '../../shared/lib/format.js';
import { getDemoApiOrigin, isPagesDemo, resolveApiAssetUrl } from '../../shared/api/demo-config.js';

export function safeImageUrl(value) {
  value = resolveApiAssetUrl(value);
  if (typeof value !== 'string') return '';
  if (value.startsWith('/') && !value.startsWith('//')) return value;
  try {
    const url = new URL(value);
    return url.protocol === 'https:' ? url.toString() : '';
  } catch { return ''; }
}

export function posterSourceAttributes(value) {
  const poster = safeImageUrl(value);
  if (!poster) return '';
  const origin = isPagesDemo() ? getDemoApiOrigin() : null;
  if (origin && poster.startsWith(`${origin}/api/v1/`)) return `data-demo-poster="${escapeHtml(poster)}"`;
  return `src="${escapeHtml(poster)}"`;
}

export function eventThumb(event) {
  const poster = safeImageUrl(event.posterUrl);
  return poster ? `<img ${posterSourceAttributes(poster)} alt="">` : '<span aria-hidden="true">✳</span>';
}

export function eventRow(event, insight) {
  return `<a class="event-list-row" href="#/events/${encodeURIComponent(event.id)}/insights">
    <span class="event-thumb">${eventThumb(event)}</span>
    <span><strong>${escapeHtml(event.title)}</strong><small>${escapeHtml(event.city)} · ${escapeHtml(dateTime(event.startsAt))}</small></span>
    <span class="amount">${money(insight?.grossRon || 0)}</span>
  </a>`;
}

export function eventCard(event) {
  const poster = safeImageUrl(event.posterUrl);
  return `<article class="organizer-event"><div class="poster">${poster ? `<img ${posterSourceAttributes(poster)} alt="Poster for ${escapeHtml(event.title)}">` : `<span>${escapeHtml(event.title)}</span>`}</div>
    <div class="detail"><h2>${escapeHtml(event.title)}</h2><p>${escapeHtml(event.city)} · ${escapeHtml(event.venue)}<br>${escapeHtml(dateTime(event.startsAt))}</p>
      <div class="detail-row"><span>${money(event.priceRon)} / ticket</span><span>${escapeHtml(event.capacity)} places</span></div>
      <div class="card-links"><a href="#/events/${encodeURIComponent(event.id)}">Edit event</a><a href="#/events/${encodeURIComponent(event.id)}/insights">Insights</a><a href="#/events/${encodeURIComponent(event.id)}/guests">Guests</a></div>
    </div></article>`;
}
