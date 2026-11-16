-- Public examples for Discover; organizers can create their own owned events.
INSERT INTO ${tikitadb}.events
    (id, organizer_id, title, city, venue, starts_at, price_ron, category, tag, description, capacity, expenses_ron)
VALUES
    ('a1000000-0000-4000-8000-000000000001', NULL, 'Bucharest Night Live', 'Bucharest', 'Control Club', to_char((now() + interval '45 days') AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'), 85, 'Live music', 'Featured', 'An evening of live music in the city.', 350, 0),
    ('a1000000-0000-4000-8000-000000000002', NULL, 'Cluj Summer Beats', 'Cluj-Napoca', 'Form Space', to_char((now() + interval '75 days') AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'), 120, 'Festival', 'Popular', 'A night of local DJs and dancing.', 500, 0),
    ('a1000000-0000-4000-8000-000000000003', NULL, 'Timisoara Jazz Session', 'Timisoara', 'Jazz Club', to_char((now() + interval '105 days') AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'), 65, 'Live music', 'New', 'Live jazz with a relaxed atmosphere.', 180, 0),
    ('a1000000-0000-4000-8000-000000000004', NULL, 'Brasov Comedy Night', 'Brasov', 'Centrul Cultural', to_char((now() + interval '135 days') AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'), 55, 'Comedy', 'Tonight', 'A stand-up showcase with Romanian performers.', 250, 0);
