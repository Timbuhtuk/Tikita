export default { title: 'Organizer / Components' };

const event = {
  title: 'Bucharest Night Live',
  city: 'Bucharest',
  venue: 'Control Club',
  price: '85 RON',
  capacity: 350
};

export const Buttons = () => `<div style="display:flex;gap:12px;flex-wrap:wrap;align-items:center;padding:24px;background:#111;border-radius:16px"><button class="primary-button">Create event</button><button class="secondary-button">Export CSV</button><button class="danger-button">Remove</button></div>`;

export const Metrics = () => `<div class="metric-grid" style="width:min(900px,92vw);margin:0"><div class="metric-card"><span>Tickets sold</span><strong>148</strong><small>Across all events</small></div><div class="metric-card"><span>Gross revenue</span><strong>12,580 RON</strong><small>Before fees</small></div><div class="metric-card"><span>Checked in</span><strong>92</strong><small>At the door</small></div><div class="metric-card"><span>Upcoming events</span><strong>3</strong><small>Published</small></div></div>`;

export const EventCard = () => `<div style="width:300px"><article class="organizer-event"><div class="poster"><span>${event.title}</span></div><div class="detail"><h2>${event.title}</h2><p>${event.city} · ${event.venue}<br>13 Dec, 20:00</p><div class="detail-row"><span>${event.price} / ticket</span><span>${event.capacity} places</span></div><div class="card-links"><a href="#">Edit event</a><a href="#">Insights</a><a href="#">Guests</a></div></div></article></div>`;

export const FormFields = () => `<div class="surface-panel" style="width:min(650px,92vw)"><h2>Create event</h2><div class="form-grid"><label>Event title<input value="${event.title}"></label><label>City<select><option>${event.city}</option></select></label><label class="wide">Description<textarea>Live music with local artists.</textarea></label></div><div class="form-actions"><button class="secondary-button">Cancel</button><button class="primary-button">Publish event</button></div></div>`;

export const StatusAndTable = () => `<div class="surface-panel" style="width:min(800px,92vw)"><h2>Guest list</h2><div class="data-table-wrap"><table class="data-table"><thead><tr><th>Guest</th><th>Tickets</th><th>Status</th></tr></thead><tbody><tr><td>Alex Guest</td><td>2</td><td><span class="status good">Checked in</span></td></tr><tr><td>Sam Guest</td><td>1</td><td><span class="status pending">Reserved</span></td></tr></tbody></table></div></div>`;
