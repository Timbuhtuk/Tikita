import { escapeHtml } from '../../shared/lib/format.js';

export async function profilePage(container, { api, profile, toast, refresh }) {
  container.innerHTML = `<div class="page-head"><div><span class="eyebrow">YOUR ACCOUNT</span><h1>Organizer profile</h1><p>Keep your workspace details current.</p></div></div><form class="surface-panel" id="profile-form" novalidate><div class="form-grid"><label>Name<input name="name" required maxlength="120" value="${escapeHtml(profile.name || '')}"></label><label>Organization name<input name="organizationName" maxlength="120" value="${escapeHtml(profile.organizationName || '')}"></label><label class="wide">Registered email<input value="${escapeHtml(profile.email || '')}" disabled></label></div><p class="form-hint">Your Tikita account has organizer access.</p><p class="form-error" id="profile-error" role="alert" hidden></p><div class="form-actions"><button class="primary-button" type="submit">Save profile</button></div></form>`;
  const form = container.querySelector('#profile-form');
  const error = container.querySelector('#profile-error');
  form.addEventListener('submit', async event => {
    event.preventDefault();
    if (!form.checkValidity()) {
      error.textContent = 'Enter your name before saving the profile.'; error.hidden = false;
      form.querySelector(':invalid')?.focus(); return;
    }
    const button = form.querySelector('button'); button.disabled = true; error.hidden = true;
    try {
      await api.updateMe({ name: form.elements.namedItem('name').value.trim(), organizationName: form.elements.namedItem('organizationName').value.trim() });
      toast('Profile saved.'); refresh();
    } catch (cause) { error.textContent = cause.message || 'Could not save profile.'; error.hidden = false; }
    finally { button.disabled = false; }
  });
}
