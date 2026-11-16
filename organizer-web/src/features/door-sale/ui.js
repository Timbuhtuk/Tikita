import { escapeHtml, money, boundedInteger } from '../../shared/lib/format.js';

export function doorSalePanel(api, events) {
  const panel = document.createElement('section');
  panel.className = 'surface-panel';
  panel.innerHTML = `<span class="eyebrow">WALK-UP GUESTS</span><h2>Door sales</h2><p>Record a cash sale or present a contactless demo. No card is read and no payment is processed.</p>
    ${events.length ? `<form class="operation-form" novalidate><label>Event<select name="eventId">${events.map(event => `<option value="${escapeHtml(event.id)}" data-price="${escapeHtml(event.priceRon)}">${escapeHtml(event.title)} · ${escapeHtml(event.city)}</option>`).join('')}</select></label><label>Tickets<input name="quantity" type="number" min="1" max="8" value="1" required></label><label>Payment<select name="paymentMethod"><option value="TAP_DEMO">Tap to Pay · demo</option><option value="CASH_DEMO">Cash · demo</option></select></label><div class="detail-line total"><span>Total</span><strong id="sale-total"></strong></div><button class="primary-button" type="submit">Complete demo sale</button></form><div class="operation-result" hidden role="status"></div>` : `<div class="empty-panel"><h2>Create an event first</h2><p>Door sales are available for events in your workspace.</p><a class="primary-button" href="#/events/new">Create event</a></div>`}`;
  if (!events.length) return panel;
  const form = panel.querySelector('form');
  const result = panel.querySelector('.operation-result');
  const total = panel.querySelector('#sale-total');
  const eventInput = form.elements.namedItem('eventId');
  const quantityInput = form.elements.namedItem('quantity');
  const paymentInput = form.elements.namedItem('paymentMethod');
  function updateTotal() {
    const price = Number(eventInput.selectedOptions[0].dataset.price);
    total.textContent = money(price * (boundedInteger(quantityInput.value, 1, 8) || 0));
  }
  eventInput.addEventListener('change', updateTotal);
  quantityInput.addEventListener('input', updateTotal);
  updateTotal();
  form.addEventListener('submit', async event => {
    event.preventDefault();
    if (!form.checkValidity()) {
      result.textContent = 'Choose between 1 and 8 tickets.'; result.hidden = false; result.classList.remove('success');
      form.querySelector(':invalid')?.focus(); return;
    }
    const quantity = boundedInteger(quantityInput.value, 1, 8);
    if (quantity === null) { result.textContent = 'Choose between 1 and 8 tickets.'; result.hidden = false; result.classList.remove('success'); return; }
    const button = form.querySelector('button[type="submit"]'); button.disabled = true;
    try {
      const booking = await api.doorSale({ eventId: eventInput.value, quantity, paymentMethod: paymentInput.value });
      result.innerHTML = `<strong>Demo sale recorded</strong><div>${escapeHtml(booking.quantity)} ticket(s) · ${money(booking.totalRon)}</div><div>Ticket code: <code>${escapeHtml(booking.ticketCode)}</code></div>`;
      result.hidden = false; result.classList.add('success');
    } catch (error) { result.textContent = error.message || 'Could not record the sale.'; result.hidden = false; result.classList.remove('success'); }
    finally { button.disabled = false; }
  });
  return panel;
}
