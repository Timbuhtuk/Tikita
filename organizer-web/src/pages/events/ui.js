import { eventCard } from '../../entities/event/ui.js';
import { escapeHtml } from '../../shared/lib/format.js';

export async function eventsPage(container, { api }) {
  const events = await api.events();
  container.innerHTML = `<div class="page-head"><div><span class="eyebrow">YOUR LINEUP</span><h1>Events</h1><p>Publish an event, change its details and follow guest activity.</p></div><div class="page-head-actions"><a class="primary-button" href="#/events/new">+ Create event</a></div></div>
    ${events.length ? `<div class="filter-bar"><input id="event-search" type="search" placeholder="Search your events" aria-label="Search your events"><select id="event-city" aria-label="Filter by city"><option value="">All cities</option>${[...new Set(events.map(item => item.city))].map(city => `<option value="${escapeHtml(city)}">${escapeHtml(city)}</option>`).join('')}</select></div><div class="events-grid" id="events-grid"></div><div class="empty-panel" id="filter-empty" hidden><h2>No matching events</h2><p>Try another search or city.</p></div>` : `<div class="empty-panel"><h2>Nothing on the calendar yet</h2><p>Your first event will appear here and in the guest app after you publish it.</p><a class="primary-button" href="#/events/new">Create event</a></div>`}`;
  if (!events.length) return;
  const grid = container.querySelector('#events-grid');
  const empty = container.querySelector('#filter-empty');
  const search = container.querySelector('#event-search');
  const city = container.querySelector('#event-city');
  function update() {
    const query = search.value.trim().toLocaleLowerCase('en');
    const selectedCity = city.value;
    const filtered = events.filter(event => (!selectedCity || event.city === selectedCity) && (!query || `${event.title} ${event.venue} ${event.city}`.toLocaleLowerCase('en').includes(query)));
    grid.innerHTML = filtered.map(eventCard).join('');
    empty.hidden = !!filtered.length;
  }
  search.addEventListener('input', update);
  city.addEventListener('change', update);
  update();
}
