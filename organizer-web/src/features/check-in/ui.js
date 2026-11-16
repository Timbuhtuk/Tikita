import { escapeHtml } from '../../shared/lib/format.js';

export function checkInPanel(api) {
  const panel = document.createElement('section');
  panel.className = 'surface-panel';
  panel.innerHTML = `<span class="eyebrow">ENTRY CONTROL</span><h2>Check in tickets</h2><p>Enter the code printed on a Tikita guest ticket. A second check will show it was already used.</p><form class="operation-form" novalidate><label>Ticket code<input name="ticketCode" autocomplete="off" spellcheck="false" required placeholder="Paste ticket code"></label><button class="primary-button" type="submit">Validate ticket</button></form><div class="operation-result" hidden role="status"></div>`;
  const form = panel.querySelector('form');
  const result = panel.querySelector('.operation-result');
  form.addEventListener('submit', async event => {
    event.preventDefault();
    const code = form.elements.namedItem('ticketCode').value.trim().toUpperCase();
    if (!code) { result.textContent = 'Enter a ticket code.'; result.hidden = false; result.classList.remove('success'); form.elements.namedItem('ticketCode').focus(); return; }
    const button = form.querySelector('button'); button.disabled = true;
    try {
      const response = await api.checkIn(code);
      const label = { ACCEPTED: 'Ticket accepted', ALREADY_USED: 'Already checked in', NOT_FOUND: 'Ticket not found' }[response.status] || response.status;
      result.innerHTML = `<strong>${escapeHtml(label)}</strong>${response.quantity ? `${escapeHtml(response.quantity)} guest(s)` : 'Check the code and try again.'}`;
      result.hidden = false;
      result.classList.toggle('success', response.status === 'ACCEPTED');
    } catch (error) { result.textContent = error.message || 'Could not validate ticket.'; result.hidden = false; result.classList.remove('success'); }
    finally { button.disabled = false; }
  });
  return panel;
}
