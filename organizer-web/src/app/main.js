import '../../../design-system/web.css';
import './styles.css';
import { api, ApiError, clearSession, getSession } from '../shared/api/client.js';
import { clearDemoApiOrigin, getDemoApiOrigin, isPagesDemo } from '../shared/api/demo-config.js';
import { renderLayout, toast } from './layout.js';
import { renderAuth } from '../features/auth/ui.js';
import { dashboardPage } from '../pages/dashboard/ui.js';
import { eventsPage } from '../pages/events/ui.js';
import { eventEditorPage } from '../pages/event-editor/ui.js';
import { insightsPage } from '../pages/insights/ui.js';
import { guestsPage } from '../pages/guests/ui.js';
import { operationsPage } from '../pages/operations/ui.js';
import { profilePage } from '../pages/profile/ui.js';
import { mountDemoPosters } from '../entities/event/posters.js';

const root = document.querySelector('#app');
let navigation = 0;
let posterMount = null;

function route() { return location.hash.slice(1) || '/dashboard'; }
function navigate(path) { if (route() === path) render(); else location.hash = path; }

async function render() {
  const current = ++navigation;
  posterMount?.dispose();
  posterMount = null;
  if (isPagesDemo() && !getDemoApiOrigin()) { renderAuth(root, () => navigate('/dashboard')); return; }
  if (!getSession()) { renderAuth(root, () => navigate('/dashboard')); return; }
  const path = route();
  try {
    const profile = await api.me();
    if (current !== navigation) return;
    if (profile.role !== 'ORGANIZER') { clearSession(); renderAuth(root, () => navigate('/dashboard')); return; }
    const page = renderLayout(root, profile, path, () => render());
    page.innerHTML = '<div class="loading-state" role="status">Loading your workspace…</div>';
    const context = { api, profile, navigate, toast, refresh: () => render() };
    if (path === '/dashboard') await dashboardPage(page, context);
    else if (path === '/events') await eventsPage(page, context);
    else if (path === '/events/new') await eventEditorPage(page, context, null);
    else if (/^\/events\/[^/]+\/insights$/.test(path)) await insightsPage(page, context, decodeURIComponent(path.split('/')[2]));
    else if (/^\/events\/[^/]+\/guests$/.test(path)) await guestsPage(page, context, decodeURIComponent(path.split('/')[2]));
    else if (/^\/events\/[^/]+$/.test(path)) await eventEditorPage(page, context, decodeURIComponent(path.split('/')[2]));
    else if (path === '/operations') await operationsPage(page, context);
    else if (path === '/profile') await profilePage(page, context);
    else { navigate('/dashboard'); return; }
    if (current === navigation) posterMount = mountDemoPosters(page);
  } catch (error) {
    if (current !== navigation) return;
    if (error instanceof ApiError && error.status === 401) { clearSession(); renderAuth(root, () => navigate('/dashboard')); return; }
    const page = root.querySelector('#page-content') || root;
    page.innerHTML = '<section class="empty-panel"><h2>Could not load this page.</h2><p id="load-error"></p><button class="primary-button" id="retry">Try again</button></section>';
    page.querySelector('#load-error').textContent = error.message || 'Check the Tikita API connection.';
    page.querySelector('#retry').addEventListener('click', render);
    if (isPagesDemo()) {
      const button = document.createElement('button');
      button.className = 'secondary-button';
      button.textContent = 'Change API address';
      button.addEventListener('click', () => { clearSession(); clearDemoApiOrigin(); render(); });
      page.querySelector('.empty-panel').append(button);
    }
  }
}

window.addEventListener('hashchange', render);
render();
