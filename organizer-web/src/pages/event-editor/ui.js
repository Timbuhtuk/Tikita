import { posterSourceAttributes, safeImageUrl } from '../../entities/event/ui.js';
import { boundedInteger, escapeHtml, localDateTime } from '../../shared/lib/format.js';

const cities = ['Bucharest', 'Cluj-Napoca', 'Timișoara', 'Iași', 'Brașov', 'Constanța'];
const categories = ['Live music', 'Electronic', 'Indie', 'Stand-up'];

function options(values, selected) {
  const choices = selected && !values.includes(selected) ? [selected, ...values] : values;
  return choices.map(value => `<option value="${escapeHtml(value)}" ${value === selected ? 'selected' : ''}>${escapeHtml(value)}</option>`).join('');
}

export async function eventEditorPage(container, { api, navigate, toast }, id) {
  const [event, insights] = id ? await Promise.all([api.event(id), api.insights(id)]) : [null, null];
  const initialDate = new Date(Date.now() + 14 * 86_400_000).toISOString();
  const poster = safeImageUrl(event?.posterUrl);
  container.innerHTML = `<div class="page-head"><div><span class="eyebrow">${event ? 'UPDATE YOUR LISTING' : 'A NEW NIGHT OUT'}</span><h1>${event ? 'Edit event' : 'Create an event'}</h1><p>Guests will see published event details in the mobile app.</p></div><div class="page-head-actions"><a class="secondary-button" href="#/events">← All events</a>${event ? `<a class="secondary-button" href="#/events/${encodeURIComponent(id)}/insights">View insights</a>` : ''}</div></div>
    <form id="event-form" class="surface-panel" novalidate>
      <h2>Poster</h2><div class="poster-preview" id="poster-preview">${poster ? `<img ${posterSourceAttributes(poster)} alt="Current event poster">` : 'Choose a JPEG or PNG poster'}</div>
      <label class="upload-label"><span class="upload-button">Upload or replace poster</span><span class="upload-file-name" id="poster-file-name">No file selected</span><input id="poster-input" name="poster" type="file" accept="image/jpeg,image/png"></label><p class="form-hint">JPEG or PNG, up to 750 KB. The event is saved first, then its poster is uploaded.</p>
      <h2 style="margin-top:28px">Event details</h2><div class="form-grid">
        <label>Event name<input name="title" required maxlength="120" value="${escapeHtml(event?.title || '')}" placeholder="A night people will remember"></label>
        <label>Venue<input name="venue" required maxlength="120" value="${escapeHtml(event?.venue || '')}" placeholder="Venue name"></label>
        <label>City<select name="city" required>${options(cities, event?.city || 'Bucharest')}</select></label>
        <label>Category<select name="category" required>${options(categories, event?.category || 'Live music')}</select></label>
        <label>Date and time<input name="startsAt" type="datetime-local" required value="${escapeHtml(localDateTime(event?.startsAt || initialDate))}"></label>
        <label>Ticket price · RON<input name="priceRon" type="number" required min="0" max="1000" step="1" value="${escapeHtml(event?.priceRon ?? 75)}"></label>
        <label>Capacity<input name="capacity" type="number" required min="1" max="2000" step="1" value="${escapeHtml(event?.capacity ?? 80)}"></label>
        <label>Estimated event costs · RON<input name="expensesRon" type="number" required min="0" max="50000" step="1" value="${escapeHtml(event?.expensesRon ?? insights?.expensesRon ?? 0)}"></label>
        <label class="wide">Short tag<input name="tag" maxlength="80" value="${escapeHtml(event?.tag || 'Organizer · new')}" placeholder="Live · intimate"></label>
        <label class="wide">Description<textarea name="description" required maxlength="2000" placeholder="What can guests expect?">${escapeHtml(event?.description || '')}</textarea></label>
      </div><p class="form-error" id="event-error" role="alert" hidden></p><div class="form-actions"><span class="form-hint">Local demo reservation flow · No payment is processed.</span><button class="primary-button" type="submit" id="save-event">${event ? 'Save changes' : 'Publish event'}</button></div>
    </form>`;
  const form = container.querySelector('#event-form');
  const fileInput = container.querySelector('#poster-input');
  const fileName = container.querySelector('#poster-file-name');
  const error = container.querySelector('#event-error');
  let objectUrl;
  fileInput.addEventListener('change', () => {
    const file = fileInput.files?.[0];
    fileName.textContent = file?.name || 'No file selected';
    if (!file) return;
    if (!['image/jpeg', 'image/png'].includes(file.type) || file.size > 750_000) {
      error.textContent = 'Choose a JPEG or PNG poster under 750 KB.'; error.hidden = false; fileInput.value = ''; fileName.textContent = 'No file selected'; return;
    }
    error.hidden = true;
    if (objectUrl) URL.revokeObjectURL(objectUrl);
    objectUrl = URL.createObjectURL(file);
    const preview = container.querySelector('#poster-preview');
    preview.innerHTML = '';
    const image = document.createElement('img'); image.src = objectUrl; image.alt = 'Selected event poster'; preview.append(image);
  });
  form.addEventListener('submit', async action => {
    action.preventDefault();
    error.hidden = true;
    if (!form.checkValidity()) {
      error.textContent = 'Complete all required fields and check the permitted values.';
      error.hidden = false;
      form.querySelector(':invalid')?.focus();
      return;
    }
    const data = new FormData(form);
    const date = new Date(String(data.get('startsAt')));
    const priceRon = boundedInteger(data.get('priceRon'), 0, 1000);
    const capacity = boundedInteger(data.get('capacity'), 1, 2000);
    const expensesRon = boundedInteger(data.get('expensesRon'), 0, 50000);
    if (Number.isNaN(date.getTime()) || (!event && date.getTime() < Date.now()) || priceRon === null || capacity === null || expensesRon === null) {
      error.textContent = 'Check the date, price, capacity and costs.'; error.hidden = false; return;
    }
    const body = {
      title: String(data.get('title')).trim(), venue: String(data.get('venue')).trim(), city: String(data.get('city')),
      category: String(data.get('category')), startsAt: date.toISOString(), priceRon, capacity, expensesRon,
      tag: String(data.get('tag')).trim(), description: String(data.get('description')).trim()
    };
    if (!body.title || !body.venue || !body.description) { error.textContent = 'Name, venue and description are required.'; error.hidden = false; return; }
    const button = container.querySelector('#save-event');
    button.disabled = true; button.textContent = 'Saving…';
    try {
      const saved = event ? await api.updateEvent(id, body) : await api.createEvent(body);
      const savedId = saved?.id || id;
      if (fileInput.files?.[0]) {
        try { await api.uploadPoster(savedId, fileInput.files[0]); }
        catch (uploadError) { toast(`Event saved, but poster upload failed: ${uploadError.message}`); navigate(`/events/${encodeURIComponent(savedId)}`); return; }
      }
      toast(event ? 'Event updated.' : 'Event published.');
      navigate('/events');
    } catch (cause) {
      error.textContent = cause.message || 'Could not save the event.'; error.hidden = false;
    } finally { button.disabled = false; button.textContent = event ? 'Save changes' : 'Publish event'; }
  });
}
