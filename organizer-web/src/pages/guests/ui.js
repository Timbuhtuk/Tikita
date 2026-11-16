import { dateTime, escapeHtml, money } from '../../shared/lib/format.js';

function guestRow(booking) {
  const checked = booking.status === 'CHECKED_IN' || !!booking.checkedInAt;
  return `<tr><td><strong>${escapeHtml(booking.guestName || 'Walk-up guest')}</strong><br><span class="muted">${escapeHtml(booking.guestEmail || '')}</span></td><td>${escapeHtml(booking.quantity)}</td><td>${money(booking.totalRon)}</td><td><code>${escapeHtml(booking.ticketCode || '')}</code></td><td><span class="status ${checked ? 'good' : 'pending'}">${checked ? 'CHECKED IN' : 'NOT CHECKED IN'}</span></td></tr>`;
}

export async function guestsPage(container, { api, toast }, id) {
  const [event, bookings] = await Promise.all([api.event(id), api.bookings(id)]);
  const sold = bookings.reduce((sum, booking) => sum + (booking.quantity || 0), 0);
  const attended = bookings.reduce((sum, booking) => sum + (booking.status === 'CHECKED_IN' || booking.checkedInAt ? booking.quantity || 0 : 0), 0);
  container.innerHTML = `<div class="page-head"><div><span class="eyebrow">GUEST LIST</span><h1>${escapeHtml(event.title)}</h1><p>${escapeHtml(dateTime(event.startsAt))} · ${sold} ticket(s) · ${attended} checked in</p></div><div class="page-head-actions"><a class="secondary-button" href="#/events/${encodeURIComponent(id)}/insights">Insights</a><button class="primary-button" type="button" id="download-csv">↓ Save guest CSV</button></div></div>
    ${bookings.length ? `<div class="data-table-wrap"><table class="data-table"><thead><tr><th>Guest</th><th>Tickets</th><th>Amount</th><th>Ticket code</th><th>Check-in</th></tr></thead><tbody>${bookings.map(guestRow).join('')}</tbody></table></div>` : `<div class="empty-panel"><h2>The list is still open</h2><p>Guest orders appear here after demo tickets are issued in the mobile app.</p></div>`}`;
  container.querySelector('#download-csv').addEventListener('click', async click => {
    const button = click.currentTarget;
    button.disabled = true;
    try {
      const blob = await api.guestCsv(id);
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = `tikita-${event.title.replace(/[^a-zA-Z0-9]+/g, '-').toLowerCase()}-guests.csv`;
      document.body.append(link); link.click(); link.remove();
      setTimeout(() => URL.revokeObjectURL(url), 60_000);
      toast('Guest CSV prepared.');
    } catch (error) { toast(error.message || 'Could not export guests.'); }
    finally { button.disabled = false; }
  });
}
