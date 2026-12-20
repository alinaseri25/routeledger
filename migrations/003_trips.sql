CREATE TABLE trips (
    id INTEGER PRIMARY KEY,
    origin_id INTEGER NOT NULL REFERENCES places(id),
    destination_id INTEGER NOT NULL REFERENCES places(id),
    activity_id INTEGER NOT NULL REFERENCES travel_activities(id),
    started_at INTEGER NOT NULL CHECK(typeof(started_at)='integer'),
    ended_at INTEGER CHECK(ended_at IS NULL OR (typeof(ended_at)='integer' AND ended_at>=started_at)),
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    deleted INTEGER NOT NULL DEFAULT 0 CHECK(deleted IN (0,1))
);
CREATE TABLE trip_stops (
    id INTEGER PRIMARY KEY,
    trip_id INTEGER NOT NULL REFERENCES trips(id),
    place_id INTEGER NOT NULL REFERENCES places(id),
    activity_id INTEGER NOT NULL REFERENCES travel_activities(id),
    occurred_at INTEGER NOT NULL CHECK(typeof(occurred_at)='integer'),
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    deleted INTEGER NOT NULL DEFAULT 0 CHECK(deleted IN (0,1))
);
CREATE INDEX trip_timeline ON trip_stops(trip_id, deleted, occurred_at);
CREATE INDEX journal_order ON trips(deleted, started_at);
PRAGMA user_version = 3;
