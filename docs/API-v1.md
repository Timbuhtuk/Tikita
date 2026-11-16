# Tikita API v1

The Java server owns business data and accounts in SQLite. The organizer website and Android guest app call the same HTTP API. JSON uses camelCase; times are ISO 8601 UTC; IDs are UUID strings. All routes live under `/api/v1`. Organizer routes require an organizer profile. Guest routes require a guest profile. A server-issued access token is sent as `Authorization: Bearer <token>` on protected routes. Clients never receive database credentials.

## Authentication and profile

- `POST /auth/signup` — `{ "name", "email", "password", "role": "GUEST" | "ORGANIZER" }`; creates a local account (password: at least 8 characters) and returns `{ "accessToken", "refreshToken", "expiresIn", "user": { "id", "name", "email", "role" } }`.
- `POST /auth/login` — `{ "email", "password" }`; same response shape.
- `POST /auth/refresh` — `{ "refreshToken" }`; same response shape.
- `GET /me` — profile `{ "id", "name", "email", "role", "organizationName" }`.
- `PUT /me` — `{ "name", "organizationName" }`; updates the caller's profile.

## Events

- `GET /events?city=&category=&q=` — public list of events, ordered by start time. Response: array of `Event`.
- `GET /events/{id}` — public `Event`.
- `POST /organizer/events` — organizer creates an event. Body: `{ "title", "city", "venue", "startsAt", "priceRon", "category", "tag", "description", "capacity", "expensesRon" }`. Returns `Event` with generated ID and owner.
- `GET /organizer/events` — caller's events.
- `PUT /organizer/events/{id}` — updates caller's event with the same editable fields.
- `POST /organizer/events/{id}/poster` — multipart form field `file`, JPEG/PNG up to 750 KB. Event's `posterUrl` points to the server's image endpoint.

`Event`: `{ "id", "title", "city", "venue", "startsAt", "priceRon", "category", "tag", "description", "capacity", "posterUrl", "organizerId" }`. Prices are integer RON, never floating point.

## Guest tickets

- `GET /me/favorites` — array of `Event`.
- `PUT /me/favorites/{eventId}` and `DELETE /me/favorites/{eventId}` — add/remove favorite.
- `POST /bookings` — `{ "eventId", "quantity" }`, quantity 1–8. Atomically checks capacity and issues one booking with a unique `ticketCode`; no real payment is processed. Returns `Booking`.
- `GET /me/bookings` — caller's bookings, newest first.

`Booking`: `{ "id", "eventId", "eventTitle", "quantity", "totalRon", "bookedAt", "ticketCode", "status", "checkedInAt" }`. Status is `RESERVED_DEMO` or `CHECKED_IN`.

## Organizer operations

- `GET /organizer/events/{id}/insights` — `{ "ticketsSold", "checkedIn", "grossRon", "feeRon", "expensesRon", "estimatedNetRon" }`. Fee is 5% of gross, rounded down to integer RON.
- `GET /organizer/events/{id}/bookings` — bookings including guest name and email, only for the event owner.
- `GET /organizer/events/{id}/guests.csv` — CSV export, only for owner.
- `POST /organizer/check-ins` — `{ "ticketCode" }`; verifies that the booking belongs to the organizer's event, and returns `{ "status": "ACCEPTED" | "ALREADY_USED" | "NOT_FOUND", "quantity", "eventId" }`. For the four ownerless seeded demo events only, any organizer may check in a ticket when they possess its opaque code.
- `POST /organizer/door-sales` — `{ "eventId", "quantity", "paymentMethod": "CASH_DEMO" | "TAP_DEMO" }`; issues a local demo booking and code, only for owner.

## Errors

Errors are JSON `{ "code", "message" }` with HTTP `400` for bad input, `401` for missing/invalid token, `403` for wrong role or event ownership, `404` for missing resource, and `409` for capacity or duplicate state conflicts. No payment, SMS, Spotify OAuth, or production inventory integration is implied by this API.
