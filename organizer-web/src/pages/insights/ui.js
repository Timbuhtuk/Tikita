import { dateTime, escapeHtml, money } from '../../shared/lib/format.js';

function metric(label, value, note) {
  return `<div class="metric-card"><span>${label}</span><strong>${escapeHtml(value)}</strong><small>${note}</small></div>`;
}

export async function insightsPage(container, { api }, id) {
  const [event, insights] = await Promise.all([api.event(id), api.insights(id)]);
  const soldPercent = Math.min(100, Math.round((insights.ticketsSold || 0) / Math.max(event.capacity, 1) * 100));
  const attendedPercent = Math.min(100, Math.round((insights.checkedIn || 0) / Math.max(insights.ticketsSold || 0, 1) * 100));
  container.innerHTML = `<div class="page-head"><div><span class="eyebrow">EVENT PERFORMANCE</span><h1>${escapeHtml(event.title)}</h1><p>${escapeHtml(dateTime(event.startsAt))} · ${escapeHtml(event.venue)}, ${escapeHtml(event.city)}</p></div><div class="page-head-actions"><a class="secondary-button" href="#/events/${encodeURIComponent(id)}">Edit event</a><a class="primary-button" href="#/events/${encodeURIComponent(id)}/guests">Open guest list</a></div></div>
    <div class="metric-grid">${metric('TICKETS SOLD', String(insights.ticketsSold || 0), `of ${escapeHtml(event.capacity)} available`)}${metric('CHECKED IN', String(insights.checkedIn || 0), 'Guests at the door')}${metric('GROSS SALES', money(insights.grossRon), 'Demo value')}${metric('ESTIMATED NET', money(insights.estimatedNetRon), 'Before taxes')}</div>
    <div class="content-grid"><section class="surface-panel"><h2>Attendance</h2><div class="stat-bars"><div><div class="stat-bar-header"><span>Tickets reserved</span><strong>${escapeHtml(insights.ticketsSold || 0)} / ${escapeHtml(event.capacity)}</strong></div><div class="stat-bar-track"><div class="stat-bar-fill" style="width:${soldPercent}%"></div></div></div><div><div class="stat-bar-header"><span>Guests checked in</span><strong>${escapeHtml(insights.checkedIn || 0)} / ${escapeHtml(insights.ticketsSold || 0)}</strong></div><div class="stat-bar-track"><div class="stat-bar-fill" style="width:${attendedPercent}%"></div></div></div></div></section>
      <section class="surface-panel"><h2>Estimate breakdown</h2><div class="detail-line"><span>Gross ticket sales</span><strong>${money(insights.grossRon)}</strong></div><div class="detail-line"><span>Platform fee · 5%</span><strong>−${money(insights.feeRon)}</strong></div><div class="detail-line"><span>Event costs</span><strong>−${money(insights.expensesRon)}</strong></div><div class="detail-line total"><span>Estimated net</span><strong>${money(insights.estimatedNetRon)}</strong></div><p class="form-hint">Demo estimate before taxes and any costs not entered. No real payments are processed.</p></section></div>`;
}
