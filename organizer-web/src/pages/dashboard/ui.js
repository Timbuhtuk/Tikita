import { eventRow } from '../../entities/event/ui.js';
import { escapeHtml, money } from '../../shared/lib/format.js';

export async function dashboardPage(container, { api, profile }) {
  const events = await api.events();
  const insights = await Promise.all(events.map(event => api.insights(event.id)));
  let tickets = 0, attended = 0, gross = 0;
  for (const item of insights) { tickets += item.ticketsSold || 0; attended += item.checkedIn || 0; gross += item.grossRon || 0; }
  container.innerHTML = `<div class="page-head"><div><span class="eyebrow">GOOD EVENING</span><h1>${escapeHtml(profile.organizationName || profile.name || 'Your promoter workspace')}</h1><p>Your events, sales and door tools in one place.</p></div><div class="page-head-actions"><a class="primary-button" href="#/events/new">+ Create event</a></div></div>
    <div class="metric-grid"><div class="metric-card"><span>EVENTS</span><strong>${events.length}</strong><small>Published demo listings</small></div><div class="metric-card"><span>TICKETS</span><strong>${tickets}</strong><small>Reservations issued</small></div><div class="metric-card"><span>ATTENDED</span><strong>${attended}</strong><small>Guests checked in</small></div><div class="metric-card"><span>GROSS SALES</span><strong>${money(gross)}</strong><small>Demo estimate · no payment processed</small></div></div>
    <div class="content-grid"><section class="surface-panel"><div class="panel-head"><h2>Your events</h2><a href="#/events">View all</a></div>
      ${events.length ? `<div class="event-list">${events.slice(0, 5).map((event, index) => eventRow(event, insights[index])).join('')}</div>` : `<div class="empty-panel"><h2>No events yet</h2><p>Create your first event post to start taking demo reservations.</p><a class="primary-button" href="#/events/new">Create an event</a></div>`}</section>
      <section class="surface-panel"><h2>Quick actions</h2><a class="quick-action" href="#/events/new"><span>＋</span><span>Create an event<small>Publish a listing for guests</small></span><span class="arrow">↗</span></a><a class="quick-action" href="#/operations"><span>▣</span><span>Scan tickets<small>Validate entry codes</small></span><span class="arrow">↗</span></a><a class="quick-action" href="#/operations"><span>◈</span><span>Record a door sale<small>Cash or contactless demo</small></span><span class="arrow">↗</span></a><p class="form-hint">Sales, tickets and check-ins are saved by the Tikita API. Payment and NFC reading are demonstrations.</p></section></div>`;
}
