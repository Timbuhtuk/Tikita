# Tikita

Tikita has one Java backend and two clients with a shared `/api/v1` contract:

| Part | Purpose | Location |
| --- | --- | --- |
| Spring Boot MVC | Local accounts, events, bookings, tickets, organizer operations | [`server/`](server/) |
| Organizer web portal | Publish events, view sales and guests, check in tickets | [`organizer-web/`](organizer-web/) |
| Native Android app in Java | Discover events, save favorites, reserve tickets, show QR | [`android/`](android/) |
| Storybook | Website, organizer portal and mobile design specimens | [`design-system/`](design-system/) |

The original SwiftUI prototype remains under `Tikita/` as a reference. The original `index.html` website prototype remains at the repository root; the organizer portal is the active web client. The API contract is in [`docs/API-v1.md`](docs/API-v1.md).

Пошаговая методичка по запуску локально и для публичного демо: [`docs/launch-guide.md`](docs/launch-guide.md).

## Database and server

The default server setup uses local accounts and `server/tikita.db` (SQLite, when started from `server/`). It does not need Supabase credentials. `TIKITA_DB_PATH` can point to another database file. The optional `supabase` profile connects the same Java API to project `kwmpiwtjormbwsdwvgyw` in Timbuhtuk's Org; today's public demo uses its isolated `tikita_demo` schema. The earlier project in the wrong organization (`lhweukzbzvsfgtybourg`) is paused and must not be used. See [`server/README.md`](server/README.md) for server options.

With JDK 17, run `cd server; .\gradlew.bat bootRun` on Windows. The organizer portal is bundled into Spring's static resources and opens at `http://localhost:8080/`. The API is at `http://localhost:8080/api/v1`.

## Builds

- Backend: from `server/`, `./gradlew test bootJar` (Windows: `.\gradlew.bat test bootJar`).
- Organizer portal: from `organizer-web/`, `npm install` then `npm run build`. Copy **the contents** of `dist/` into `server/src/main/resources/static/` after web changes.
- Android: from `android/`, `./gradlew :app:assembleDebug :app:testDebugUnitTest` with JDK 17 and Android SDK Platform/Build Tools 36. The debug APK targets `http://10.0.2.2:8080` on an emulator; use `-PtikitaApiBaseUrl=https://your-api.example` for a deployed server.
- Storybook: from `design-system/`, `npm install` then `npm run storybook`, or `npm run build-storybook` for static output.

Run `powershell -ExecutionPolicy Bypass -File scripts/build-demo-pages.ps1` to assemble the organizer demo and Storybook into `.demo-pages/`. Node and the `design-system` dependencies must be installed first. Only the static organizer files are published to [Tikita-web-demo](https://github.com/Timbuhtuk/Tikita-web-demo), and the catalog files are published separately to [Tikita-storybook](https://github.com/Timbuhtuk/Tikita-storybook). Their live Pages URLs are [organizer demo](https://timbuhtuk.github.io/Tikita-web-demo/) and [Storybook](https://timbuhtuk.github.io/Tikita-storybook/).

The Java API runs outside Pages. Today's tunnel forwards to the local Supabase-backed Java process on port 8081. Paste ngrok's public HTTPS URL into the Pages demo. For a SQLite fallback, start the Java server with `TIKITA_DEMO_MODE=true`, `TIKITA_DB_PATH=./build/live.demo.db` and `TIKITA_CORS_ORIGIN=https://timbuhtuk.github.io`, then run `ngrok http 8080`. Real account sign-in stays on the locally served portal. The ngrok agent needs an account authtoken configured on the host; never put it in this repository or share it with the web client.

To start the Supabase demo, run `powershell -ExecutionPolicy Bypass -File scripts/start-supabase-demo.ps1` in a local PowerShell window and enter the database password at its hidden prompt. It starts a Java process on port 8081 using the private `tikita_demo` schema. Check `/api/v1/health` locally before forwarding ngrok to port 8081. The script does not store the password in Git or send it to the browser.

Reservations and door sales are demo flows. They enforce server-side capacity and issue ticket codes, but do not charge cards. The original prototype's Spotify, SMS and payment integrations were likewise simulated. A server deployment, payment provider and Android device walkthrough are still needed for a public production service.
