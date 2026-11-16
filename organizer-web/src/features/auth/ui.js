import { api, clearSession, setSession } from '../../shared/api/client.js';
import { clearDemoApiOrigin, getDemoApiOrigin, isPagesDemo, setDemoApiOrigin } from '../../shared/api/demo-config.js';
import { escapeHtml } from '../../shared/lib/format.js';

const art = `<section class="auth-art"><img class="auth-logo" src="./tikita-logo.svg" alt="Tikita"><div class="auth-art-copy"><span>FOR THE PEOPLE WHO MAKE NIGHTS HAPPEN</span><h1>Every great night starts here.</h1><p>Publish events, follow your sales and welcome guests from one place.</p></div><img class="auth-sketch" src="./tikita-sketch.svg" alt=""></section>`;

function renderDemoAuth(root, onAuthorized) {
  const origin = getDemoApiOrigin();
  root.innerHTML = `<div class="auth-shell">${art}<section class="auth-panel"><div class="auth-card"><span class="eyebrow">TIKITA · PUBLIC DEMO</span>
    <h2>${origin ? 'Your demo is ready.' : 'Connect the demo.'}</h2>
    <p class="muted">${origin ? 'Use the public demo account to enter the organizer workspace.' : 'Paste the public HTTPS URL of the Tikita API tunnel.'}</p>
    ${origin ? `<div class="demo-api-address"><span>CONNECTED API</span><strong>${escapeHtml(origin)}</strong></div><button class="primary-button demo-enter" id="demo-enter" type="button">Enter demo</button><button class="auth-switch" id="demo-change" type="button">Change API address</button>`
      : `<form id="demo-api-form" novalidate><label>Public HTTPS tunnel URL<input name="apiOrigin" type="url" inputmode="url" autocomplete="url" placeholder="https://your-tunnel.example" required></label><button class="primary-button" type="submit">Connect API</button></form>`}
    <p class="form-error" id="demo-error" role="alert" hidden></p><p class="auth-note">This is a public demonstration. The API tunnel must be running and demo login enabled on the server. No payment is processed.</p>
  </div></section></div>`;
  const error = root.querySelector('#demo-error');
  if (!origin) {
    root.querySelector('#demo-api-form').addEventListener('submit', event => {
      event.preventDefault();
      const input = event.currentTarget.elements.namedItem('apiOrigin');
      try { setDemoApiOrigin(input.value); renderDemoAuth(root, onAuthorized); }
      catch (cause) { error.textContent = cause.message; error.hidden = false; }
    });
    return;
  }
  root.querySelector('#demo-change').addEventListener('click', () => {
    clearSession(); clearDemoApiOrigin(); renderDemoAuth(root, onAuthorized);
  });
  root.querySelector('#demo-enter').addEventListener('click', async event => {
    const button = event.currentTarget;
    button.disabled = true; button.textContent = 'Entering…'; error.hidden = true;
    try {
      const session = await api.demoLogin();
      if (!session?.accessToken || session.user?.role !== 'ORGANIZER') throw new Error('Demo login did not return an organizer session.');
      setSession(session);
      onAuthorized();
    } catch (cause) {
      error.textContent = cause.message || 'Could not enter the demo. Check the tunnel URL and server.';
      error.hidden = false;
    } finally { button.disabled = false; button.textContent = 'Enter demo'; }
  });
}

export function renderAuth(root, onAuthorized) {
  if (isPagesDemo()) { renderDemoAuth(root, onAuthorized); return; }
  root.innerHTML = `
    <div class="auth-shell">
      ${art}
      <section class="auth-panel"><div class="auth-card"><span class="eyebrow">TIKITA FOR ORGANIZERS</span><h2 id="auth-heading">Welcome back.</h2><p class="muted" id="auth-subtitle">Sign in to manage your events.</p>
        <form id="auth-form" novalidate><label id="name-wrap" hidden>Organization or your name<input name="name" autocomplete="organization" minlength="2" maxlength="120"></label><label>Email<input name="email" type="email" autocomplete="email" required></label><label>Password<input name="password" type="password" autocomplete="current-password" required></label><p class="form-error" id="auth-error" role="alert" hidden></p><button class="primary-button" id="auth-submit" type="submit">Sign in</button></form>
        <button class="auth-switch" type="button" id="auth-switch">New here? Create an organizer account</button><p class="auth-note">Your account is handled by the Tikita API. No payment service is connected.</p>
      </div></section>
    </div>`;
  const form = root.querySelector('#auth-form');
  const error = root.querySelector('#auth-error');
  let signup = false;
  root.querySelector('#auth-switch').addEventListener('click', () => {
    signup = !signup;
    root.querySelector('#auth-heading').textContent = signup ? 'Start your workspace.' : 'Welcome back.';
    root.querySelector('#auth-subtitle').textContent = signup ? 'Create a free demo organizer account.' : 'Sign in to manage your events.';
    root.querySelector('#name-wrap').hidden = !signup;
    root.querySelector('input[name="name"]').required = signup;
    root.querySelector('input[name="password"]').autocomplete = signup ? 'new-password' : 'current-password';
    root.querySelector('input[name="password"]').minLength = signup ? 8 : 0;
    root.querySelector('#auth-submit').textContent = signup ? 'Create account' : 'Sign in';
    root.querySelector('#auth-switch').textContent = signup ? 'Already have an account? Sign in' : 'New here? Create an organizer account';
    error.hidden = true;
  });
  form.addEventListener('submit', async event => {
    event.preventDefault();
    error.hidden = true;
    if (!form.checkValidity()) {
      error.textContent = signup ? 'Enter your name, a valid email and a password of at least 8 characters.' : 'Enter a valid email and password.';
      error.hidden = false;
      form.querySelector(':invalid')?.focus();
      return;
    }
    const button = root.querySelector('#auth-submit');
    button.disabled = true;
    button.textContent = signup ? 'Creating account…' : 'Signing in…';
    try {
      const values = new FormData(form);
      const session = signup
        ? await api.signup(String(values.get('name')).trim(), String(values.get('email')).trim(), String(values.get('password')))
        : await api.login(String(values.get('email')).trim(), String(values.get('password')));
      if (session.confirmationRequired || !session.accessToken) {
        error.textContent = 'Check your email to confirm the account, then sign in.';
        error.hidden = false;
        return;
      }
      if (session.user?.role && session.user.role !== 'ORGANIZER') {
        error.textContent = 'This account is for the Tikita guest app. Use an organizer account here.';
        error.hidden = false;
        return;
      }
      setSession(session);
      onAuthorized();
    } catch (cause) {
      error.textContent = cause.message || 'Could not sign in.';
      error.hidden = false;
    } finally {
      button.disabled = false;
      button.textContent = signup ? 'Create account' : 'Sign in';
    }
  });
}
