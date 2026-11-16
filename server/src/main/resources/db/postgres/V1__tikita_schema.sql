CREATE SCHEMA IF NOT EXISTS ${tikitadb};
REVOKE ALL ON SCHEMA ${tikitadb} FROM PUBLIC;

-- IDs and UTC timestamps are text to share one Java repository implementation
-- with the local SQLite profile. The Java API validates IDs and writes ISO 8601.
CREATE TABLE ${tikitadb}.profiles (
    id text PRIMARY KEY,
    email text NOT NULL UNIQUE,
    name text NOT NULL,
    role text NOT NULL CHECK (role IN ('GUEST', 'ORGANIZER')),
    organization_name text,
    password_hash text NOT NULL,
    created_at text NOT NULL DEFAULT to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
);

CREATE TABLE ${tikitadb}.sessions (
    id text PRIMARY KEY,
    user_id text NOT NULL REFERENCES ${tikitadb}.profiles(id) ON DELETE CASCADE,
    access_hash text NOT NULL UNIQUE,
    refresh_hash text NOT NULL UNIQUE,
    access_expires_at bigint NOT NULL,
    refresh_expires_at bigint NOT NULL
);
CREATE INDEX sessions_user_idx ON ${tikitadb}.sessions(user_id);

CREATE TABLE ${tikitadb}.events (
    id text PRIMARY KEY,
    organizer_id text REFERENCES ${tikitadb}.profiles(id),
    title text NOT NULL,
    city text NOT NULL,
    venue text NOT NULL,
    starts_at text NOT NULL,
    price_ron integer NOT NULL CHECK (price_ron >= 0),
    category text NOT NULL,
    tag text NOT NULL,
    description text NOT NULL,
    capacity integer NOT NULL CHECK (capacity > 0),
    tickets_sold integer NOT NULL DEFAULT 0 CHECK (tickets_sold >= 0 AND tickets_sold <= capacity),
    expenses_ron integer NOT NULL DEFAULT 0 CHECK (expenses_ron >= 0),
    poster_data bytea,
    poster_mime text,
    created_at text NOT NULL DEFAULT to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"')
);
CREATE INDEX events_starts_at_idx ON ${tikitadb}.events(starts_at);
CREATE INDEX events_organizer_idx ON ${tikitadb}.events(organizer_id);

CREATE TABLE ${tikitadb}.bookings (
    id text PRIMARY KEY,
    event_id text NOT NULL REFERENCES ${tikitadb}.events(id),
    guest_id text REFERENCES ${tikitadb}.profiles(id),
    guest_name text NOT NULL,
    guest_email text NOT NULL,
    quantity integer NOT NULL CHECK (quantity BETWEEN 1 AND 8),
    total_ron integer NOT NULL CHECK (total_ron >= 0),
    source text NOT NULL,
    ticket_code text NOT NULL UNIQUE,
    booked_at text NOT NULL DEFAULT to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
    checked_in_at text
);
CREATE INDEX bookings_event_idx ON ${tikitadb}.bookings(event_id);
CREATE INDEX bookings_guest_idx ON ${tikitadb}.bookings(guest_id, booked_at DESC);

CREATE TABLE ${tikitadb}.favorites (
    guest_id text NOT NULL REFERENCES ${tikitadb}.profiles(id) ON DELETE CASCADE,
    event_id text NOT NULL REFERENCES ${tikitadb}.events(id) ON DELETE CASCADE,
    PRIMARY KEY (guest_id, event_id)
);

-- The schema stays outside Supabase Data API. Only the Java backend connects
-- with the database credentials and enforces account roles and ownership.
ALTER TABLE ${tikitadb}.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE ${tikitadb}.sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE ${tikitadb}.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE ${tikitadb}.bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE ${tikitadb}.favorites ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON ALL TABLES IN SCHEMA ${tikitadb} FROM PUBLIC, anon, authenticated;
