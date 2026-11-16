import { escapeHtml } from '../shared/lib/format.js';
import { clearSession } from '../shared/api/client.js';

const links = [
  ['/dashboard', 'Overview', '◧'],
  ['/events', 'Events', '▦'],
  ['/operations', 'At the door', '▣'],
  ['/profile', 'Profile', '◯']
];

export function renderLayout(root, profile, route, onLogout) {
  const active = route.startsWith('/events') ? '/events' : route;
  root.innerHTML = `
    <div class="app-shell">
      <aside class="app-sidebar" id="sidebar">
        <a class="app-logo" href="#/dashboard" aria-label="Tikita organizer home"><img src="./tikita-logo.svg" alt="Tikita"></a>
        <div class="sidebar-caption">ORGANIZER WORKSPACE</div>
        <nav class="app-nav" aria-label="Organizer navigation">
          ${links.map(([path, label, icon]) => `<a href="#${path}" class="app-nav-link ${active === path ? 'active' : ''}" ${active === path ? 'aria-current="page"' : ''}><span aria-hidden="true">${icon}</span>${label}</a>`).join('')}
        </nav>
        <div class="sidebar-bottom">
          <div class="workspace-identity"><span class="avatar">${escapeHtml((profile.name || profile.email || 'T').slice(0, 1).toUpperCase())}</span><span><strong>${escapeHtml(profile.organizationName || profile.name || 'Your workspace')}</strong><small>${escapeHtml(profile.email || '')}</small></span></div>
          <button type="button" class="text-button" id="logout">Sign out</button>
        </div>
      </aside>
      <div class="app-workspace">
        <header class="app-header"><button type="button" class="menu-toggle" id="menu-toggle" aria-label="Open navigation">☰</button><div class="header-brand">TIKITA <span>/ PROMOTER</span></div><span class="demo-pill">DEMO WORKSPACE</span></header>
        <main id="page-content" class="app-content" tabindex="-1"></main>
      </div>
    </div>
    <div id="toast" class="app-toast" role="status" aria-live="polite"></div>`;
  root.querySelector('#logout').addEventListener('click', () => { clearSession(); onLogout(); });
  root.querySelector('#menu-toggle').addEventListener('click', () => root.querySelector('#sidebar').classList.toggle('open'));
  root.querySelectorAll('.app-nav-link').forEach(link => link.addEventListener('click', () => root.querySelector('#sidebar').classList.remove('open')));
  return root.querySelector('#page-content');
}

export function toast(message) {
  const target = document.querySelector('#toast');
  if (!target) return;
  target.textContent = message;
  target.classList.add('visible');
  clearTimeout(toast.timer);
  toast.timer = setTimeout(() => target.classList.remove('visible'), 4200);
}
