CREATE TABLE profiles (
    id TEXT PRIMARY KEY,
    email TEXT NOT NULL UNIQUE COLLATE NOCASE,
    name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('GUEST', 'ORGANIZER')),
    organization_name TEXT,
    password_hash TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE sessions (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    access_hash TEXT NOT NULL UNIQUE,
    refresh_hash TEXT NOT NULL UNIQUE,
    access_expires_at INTEGER NOT NULL,
    refresh_expires_at INTEGER NOT NULL
);
CREATE INDEX sessions_user_idx ON sessions(user_id);

CREATE TABLE events (
    id TEXT PRIMARY KEY,
    organizer_id TEXT REFERENCES profiles(id),
    title TEXT NOT NULL,
    city TEXT NOT NULL,
    venue TEXT NOT NULL,
    starts_at TEXT NOT NULL,
    price_ron INTEGER NOT NULL CHECK (price_ron >= 0),
    category TEXT NOT NULL,
    tag TEXT NOT NULL,
    description TEXT NOT NULL,
    capacity INTEGER NOT NULL CHECK (capacity > 0),
    tickets_sold INTEGER NOT NULL DEFAULT 0 CHECK (tickets_sold >= 0 AND tickets_sold <= capacity),
    expenses_ron INTEGER NOT NULL DEFAULT 0 CHECK (expenses_ron >= 0),
    poster_data BLOB,
    poster_mime TEXT,
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX events_starts_at_idx ON events(starts_at);
CREATE INDEX events_organizer_idx ON events(organizer_id);

CREATE TABLE bookings (
    id TEXT PRIMARY KEY,
    event_id TEXT NOT NULL REFERENCES events(id),
    guest_id TEXT REFERENCES profiles(id),
    guest_name TEXT NOT NULL,
    guest_email TEXT NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity BETWEEN 1 AND 8),
    total_ron INTEGER NOT NULL CHECK (total_ron >= 0),
    source TEXT NOT NULL,
    ticket_code TEXT NOT NULL UNIQUE,
    booked_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
    checked_in_at TEXT
);
CREATE INDEX bookings_event_idx ON bookings(event_id);
CREATE INDEX bookings_guest_idx ON bookings(guest_id, booked_at DESC);

CREATE TABLE favorites (
    guest_id TEXT NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    event_id TEXT NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    PRIMARY KEY (guest_id, event_id)
);
