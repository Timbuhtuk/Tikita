# Tikita organizer web

Organizer workspace built with vanilla JavaScript and Vite. The code follows Feature-Sliced Design boundaries: `app` owns routing and layout, `pages` compose screens, `features` own user actions, `entities` render event data, and `shared` contains API and formatting helpers. The existing Tikita web stylesheet is imported from `../design-system/web.css`.

## Run

Install dependencies with `npm install` in this directory, then use `npm run dev`. Vite proxies `/api` to `http://localhost:8080`. Set `VITE_API_BASE_URL` to override the default `/api/v1` route. `npm run build` generates `dist/`; `npm test` runs the Node tests.

The production build uses relative asset URLs and hash routes, so its `dist/` contents can be served by Spring Boot at `/` or published to GitHub Pages. On the local server it calls `/api/v1` on the same origin and shows normal email/password sign-in. On `*.github.io` it asks for a public HTTPS tunnel URL, saves it in `sessionStorage`, and shows **Enter demo**, which calls `POST /api/v1/auth/demo`. No rebuild is needed when the tunnel URL changes. The backend must allow the Pages origin through CORS and explicitly enable the demo endpoint. The client never receives database credentials.

In Pages mode, API requests and poster downloads send `ngrok-skip-browser-warning: true` for ngrok free tunnels. Poster images are loaded through JavaScript as Blob URLs and released when removed or when the page changes. Local server images use normal `<img>` URLs.

## Organizer flows

Sign up or sign in, edit your profile, create and edit events, upload a JPEG/PNG poster (750 KB limit), inspect ticket and revenue estimates, export the guest CSV, check in ticket codes, and record a demo walk-up sale. All event, booking, and profile data comes from the shared Java API. Sign-in tokens are kept in browser session storage. Payment and NFC reading are explicitly demonstrations.
