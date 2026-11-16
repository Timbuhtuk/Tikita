# Tikita Java API

The Spring Boot MVC server serves the organizer website and Android app from one `/api/v1` API. It uses local SQLite by default, with an optional Supabase Postgres storage profile. Authentication remains in the Java server in both modes.

## Run

Install JDK 17 or newer, then from `server/` run `./gradlew bootRun` (Windows: `./gradlew.bat bootRun`). The server listens on `http://localhost:8080` and binds to the local loopback interface by default. Set `TIKITA_SERVER_ADDRESS` to another interface address if a physical Android device must reach it. The built organizer website is served at `/`; the mobile app uses `/api/v1`.

The SQLite file is `server/tikita.db` when started from `server/`. Set `TIKITA_DB_PATH` to use another path, for example `TIKITA_DB_PATH=T:/data/tikita.db`. This path is relative to the process working directory if it is not absolute. The directory for a custom path must already exist. The database file and its WAL/shm files are excluded from Git. Flyway creates the tables and four future demo events on first start. These dates are fixed at migration time; create real events before they pass.

For a public demo through a temporary HTTPS tunnel, set both `TIKITA_DEMO_MODE=true` and `TIKITA_DB_PATH=./tikita.demo.db` before starting. The path must be explicit, different from `./tikita.db`, and end in `.demo.db`. A new file is initialized and marked as a demo database; an existing SQLite file without that marker is rejected at startup. Keep all real accounts and tickets in the normal database. The server binds to `127.0.0.1` by default, so the tunnel should forward to local port 8080.

`POST /api/v1/auth/demo` requires no body or password. It creates or reuses a dedicated demo organizer and returns the same session JSON as `/auth/login`: `accessToken`, `refreshToken`, `expiresIn`, `user`, `confirmationRequired: false`. The route returns HTTP 404 when demo mode is off. Anyone with the public demo URL can obtain an organizer session in the isolated demo database, so use this only for temporary demonstrations and discard the demo file afterward.

To test and build: `./gradlew test bootJar`. The SQLite integration tests use `server/build/test-tikita.db`; they do not touch the normal database. The executable JAR is `build/libs/tikita-server-1.0.0.jar` and can be started with `java -jar build/libs/tikita-server-1.0.0.jar` from `server/`.

## Supabase Postgres storage

For the optional profile, create or use an empty Tikita Supabase project and copy the **Session pooler** details from its Connect dialog (port 5432). Set the variables below on the Java server only, then run from `server/` with `SPRING_PROFILES_ACTIVE=supabase`:

```text
SUPABASE_DB_URL=jdbc:postgresql://<pooler-host>:5432/postgres?sslmode=require
SUPABASE_DB_USER=postgres.<project-ref>
SUPABASE_DB_PASSWORD=<database-password>
SPRING_PROFILES_ACTIVE=supabase
```

Flyway uses `src/main/resources/db/postgres/` to create the private `tikita` schema and seed public example events. The schema is outside the Supabase Data API; RLS and revoked client grants provide defense in depth. The Java server connects with the database credentials, verifies its own access tokens and enforces roles and event ownership. **Supabase Auth is not used** in this profile. Do not put the database URL, username or password in GitHub Pages or the Android app. The SQLite tests are forced to the `default` profile even if the shell has `SPRING_PROFILES_ACTIVE=supabase`.

For today's passwordless Pages demonstration on the **new, empty** project `kwmpiwtjormbwsdwvgyw`, also set `TIKITA_DEMO_MODE=true` and `TIKITA_SCHEMA=tikita_demo`. The session pooler username must be exactly `postgres.kwmpiwtjormbwsdwvgyw`; the JDBC URL must use the TLS session pooler on port 5432 with `sslmode=require` (or `verify-full`). Startup rejects any other project, schema or pre-existing unmarked schema. Flyway creates `tikita_demo`, and the server marks it as a demo schema after migrations. `/api/v1/auth/demo` then returns the same local session JSON as `/auth/login`. Anyone with the temporary HTTPS tunnel URL can obtain an organizer session in this isolated schema; do not put real accounts or tickets there. Without these demo settings, `/auth/demo` remains disabled. SQLite demo mode continues to require its own `.demo.db` file.

The Postgres migration set targets a new, empty `tikita` schema. Existing SQLite accounts, tickets and posters are not automatically copied. If a previous Tikita schema was already applied manually, reconcile it before starting Flyway. Live Supabase connectivity and migrations require the project connection details and are not covered by the local SQLite tests.

## Authentication and data

`POST /api/v1/auth/signup` creates an account in the selected database and an immediate session. Passwords require at least eight characters and are stored as salted PBKDF2-HMAC-SHA256 hashes with 310,000 iterations. `POST /api/v1/auth/login` verifies the password. Access tokens expire after 30 minutes; refresh tokens after 30 days. Only SHA-256 token digests are stored. Refresh rotates the token pair and invalidates the previous refresh token. All roles and event ownership come from the selected database; clients never get direct database access.

Bookings and door sales issue `RESERVED_DEMO` tickets without charging money. Each booking first atomically increments `tickets_sold` only if capacity allows, then inserts the booking in the same transaction. Check-in is idempotent and checks event ownership. The ownerless seeded demo events may be scanned by any organizer only with the opaque ticket code; their guest lists and reports remain unavailable to organizers. Posters are limited to 750 KB JPEG/PNG and stored in the selected database for this prototype.

SQLite migrations in `src/main/resources/db/migration/` run only in the default profile. Postgres migrations in `src/main/resources/db/postgres/` run only in the Supabase profile.
