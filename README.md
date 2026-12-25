# RouteLedger

RouteLedger is a local-first trip journal for **desktop and Android**, built with **C++20 + Qt 6 / Qt Quick (QML)** and **SQLite**. It records trips made up of an origin, a destination, and optional intermediate stops, where each event carries a place, a reusable "travel activity" (walking, waiting for a bus, driving, ...), and a timestamp. All data lives in a single local SQLite database — no accounts, no cloud, no sync.

This README is the entry point for both **engineers** and **AI agents**. For deeper design decisions and the phased plan, see:

- `docs/ROADMAP.md` — product goal, definitive decisions, staged plan, open decisions.
- `docs/STRUCTURE.md` — QML structure rules, UI settings persistence, JSON transfer contract, database notes.

---

## 1. What the app does today

Implemented features (schema version 3):

- **Trips journal** (`HomePage`): list of trips (in-progress vs. completed), create/edit/delete trips, add/edit/delete intermediate stops, and "finish" a trip by setting its arrival time.
- **Places catalog** (`PlacesPage`): shared list of places used as origins, destinations and stops. Name required; address/description optional; optional coordinates (lat/lon pair) with a "use current location" button backed by Qt Positioning.
- **Travel activities catalog** (`ActivitiesPage`): reusable activities referenced by trips and stops. Name required; description optional.
- **Search**: literal substring search (case-insensitive) over place name/address and activity name/description.
- **JSON transfer** (`JsonTransfer`): export/import a consistent snapshot of `all`, `places`, `travel_activities`, `trips`, `trip_stops`, or `ui_settings`. Import is **additive merge** (not a restore) with duplicate-name resolution.
- **Localization / calendar**: switch between **English · Gregorian** and **Persian · Jalali** dates for display and date entry (`dateLanguage` in the layout JSON).
- **Theme**: light / dark / system (`themeMode` in the layout JSON).
- **Soft delete** everywhere: removing a place, activity, trip or stop sets `deleted = 1`; rows are never physically removed so historical references survive.

Not yet implemented (see `docs/ROADMAP.md`): expenses/amounts, analytics/reports/charts, cross-device backup verification, packaging/auto-update, translations catalogs.

---

## 2. Tech stack & requirements

| Concern | Choice |
|---|---|
| Language | C++20 |
| UI | Qt 6 / Qt Quick (`QtQuick`, `QtQuick.Controls.Basic`, `QtQuick.Layouts`) |
| Build | CMake ≥ 3.16, `qt_standard_project_setup(REQUIRES 6.10)` (built locally with Qt 6.12) |
| Database | SQLite via `Qt6::Sql` (QSQLITE driver) |
| Location | `Qt6::Positioning` (place coordinates) |
| Platforms | Desktop (Linux/Windows/macOS) and Android |
| App version | `version.txt` → `0.1.02` (generated into `version.h`) |

Qt modules linked: `Qt6::Quick`, `Qt6::QuickControls2`, `Qt6::Sql`, `Qt6::Positioning`.

---

## 3. Repository layout

```
RouteLedger/
├── CMakeLists.txt            # Build target, QML module, embedded resources
├── version.txt / version.h.in# Version source of truth (0.1.02) → generated version.h
├── main.cpp                  # App entry: creates uiBackend, loads Main.qml
├── Main.qml                  # Application shell (header, pages, toast, theme, layout)
├── uibackend.h/.cpp          # QML-facing bridge; owns the storage thread
├── ledgerstore.h/.cpp        # SQLite owner: open/migrate + places/activities/layout
├── trips.cpp                 # Trip & stop load/change (part of LedgerStore)
├── tripcalendar.cpp          # Calendar/date helpers (part of uiBackend)
├── jsontransfer.cpp          # JSON export/import + merge (part of LedgerStore)
├── migrations/               # Versioned SQL migrations (001, 002, 003)
├── pages/                    # HomePage, PlacesPage, ActivitiesPage
├── components/               # Reusable QML: editors, cards, calendar, transfer, toast...
├── theme/LedgerTheme.qml     # Semantic colors + light/dark/system mode
├── assets/                   # App icon: icon.svg (source) + icon-256/512/1024.png
├── android/                  # Android packaging (manifest, gradle, Kotlin sources)
├── docs/                     # ROADMAP.md, STRUCTURE.md
├── importedcontent/          # Optional Figma-to-Qt download hook (empty)
├── componnents/              # Empty (typo leftover — ignore)
└── build/                    # Local build output (git-ignored)
```

> Note: `components/RouteExample.qml` is a leftover design sample — it is **not** registered in `CMakeLists.txt` and not referenced by `Main.qml`.

**App icon.** `assets/icon.svg` is the vector source; `assets/icon-256.png` is embedded as a Qt resource (`:/assets/icon-256.png`) and applied via `QGuiApplication::setWindowIcon` in `main.cpp` (desktop window/taskbar icon). On Android the manifest points at `@mipmap/icon`, served from `android/res/mipmap-{ldpi…xxxhdpi}/icon.png` (36/48/72/96/144/192 px), all downscaled from `assets/icon-1024.png`.

---

## 4. Architecture

The app follows a thin, explicit boundary between QML (presentation) and C++ (data + rules). SQL never appears in QML.

```
QML (Main.qml, pages/, components/)
        │  Q_INVOKABLE calls        ▲  signals (results, *Changed, *Loaded)
        ▼                           │
uiBackend  (uibackend.h/.cpp)  — lives on the GUI thread
        │  QMetaObject::invokeMethod (queued)   ▲ signals forwarded
        ▼                                       │
LedgerStore (ledgerstore.*, trips.cpp, jsontransfer.cpp) — lives on storageThread
        │
        ▼
SQLite  (AppDataLocation/RouteLedger.sqlite)
```

### 4.1 Threading model

- `uiBackend` is created in `main.cpp` and injected into QML as the initial property `backend`.
- Its constructor creates a `LedgerStore`, moves it to a dedicated `QThread storageThread`, and starts the thread.
- Every `uiBackend` method marshals work to the store with `QMetaObject::invokeMethod(...)` (queued), so **all SQLite I/O happens off the UI thread**.
- Store signals are connected straight through to `uiBackend` signals (queued back to the GUI thread), which QML listens to via `Connections`.
- On shutdown, `~uiBackend` flushes the store (`BlockingQueuedConnection`), quits and waits for the thread.

### 4.2 `uiBackend` API (QML-facing)

Invokable commands (QML → C++):

| Method | Purpose |
|---|---|
| `loadLayout()` | Open DB, migrate, emit `layoutLoaded(json, ready)` |
| `saveLayout(json)` | Persist the UI layout JSON (emits `layoutFailed` on error) |
| `searchPlaces(term)` / `savePlace(map)` / `removePlace(id)` | Places catalog |
| `searchActivities(term)` / `saveActivity(map)` / `removeActivity(id)` | Activities catalog |
| `loadTrips()` | Load trips + nested stops |
| `changeTrip(action, data)` | Create/edit/delete trips & stops, finish trip |
| `transfer(url, scope, importing)` | JSON export/import |
| `resolveImport(answers)` | Resolve duplicate-name conflicts during import |
| `calendarMonth(seconds, persian, offset)` | Month grid data for the date picker |
| `localTime(y,m,d,h,min,persian)` | Local wall-clock → UTC seconds (or `""` if invalid/ambiguous) |
| `displayTime(seconds, persian)` | UTC seconds → formatted local date/time string |

Signals (C++ → QML): `layoutLoaded`, `layoutFailed`, `placesLoaded`, `placeChanged`, `activitiesLoaded`, `activityChanged`, `tripsLoaded`, `tripChanged`, `duplicatesFound`, `transferDone`.

### 4.3 `changeTrip` actions

`changeTrip(action, data)` runs inside a transaction and enforces time-range rules in SQL:

- `create` — insert a trip (origin, destination, activity, departure time). Referenced place/activity must exist and be active.
- `edit` — update a trip; departure must stay ≤ arrival and ≤ earliest stop.
- `finish` — set `ended_at`; must be ≥ departure and ≥ all stops.
- `addStop` — add a stop only while the trip is open (`ended_at IS NULL`) and after departure.
- `editStop` / `deleteStop` — modify/soft-delete a stop within the trip's time range.
- `deleteTrip` — soft-delete the trip **and** its stops in the same transaction.

On success it emits `tripChanged("")` and reloads trips; on failure it rolls back and emits `tripChanged(error)`.

---

## 5. Data model

Schema version is tracked with SQLite `PRAGMA user_version` and advanced by sequential migrations in `migrations/`. Migrations are embedded as Qt resources (`:/migrations/...`). **Never edit an applied migration — add a new one.**

### 5.1 Tables

**`places`** (migration 001) — shared catalog for origins, destinations and stops.
`id`, `name` (required, non-blank), `address`, `description`, `latitude`, `longitude` (nullable, must be a valid pair; lat ∈ [-90,90], lon ∈ [-180,180]), `created_at`, `updated_at` (int64 UTC seconds), `deleted` (0/1).

**`ui_settings`** (migration 001) — single row (`id = 1`) holding the UI `layout` JSON document (theme mode, date language, ...).

**`travel_activities`** (migration 002) — reusable activities.
`id`, `name` (required), `description`, `created_at`, `updated_at`, `deleted`.

**`trips`** (migration 003) — `id`, `origin_id`→places, `destination_id`→places, `activity_id`→travel_activities, `started_at` (UTC secs), `ended_at` (nullable, ≥ `started_at`), `created_at`, `updated_at`, `deleted`.

**`trip_stops`** (migration 003) — `id`, `trip_id`→trips, `place_id`→places, `activity_id`→travel_activities, `occurred_at` (UTC secs), `created_at`, `updated_at`, `deleted`. Order equal timestamps by stop `id`.

Indexes: `trip_timeline(trip_id, deleted, occurred_at)`, `journal_order(deleted, started_at)`.

Foreign keys are enforced (`PRAGMA foreign_keys = ON` is verified on every connection). Deletes are always soft (`deleted = 1`) — no cascading hard deletes.

### 5.2 Time & date contract (definitive — do not change without an ADR)

- All persisted times are **int64 seconds from the Unix epoch in UTC**, stored in SQLite `INTEGER` columns. Never store milliseconds/microseconds or local-formatted text.
- The device timezone is used **only** for display and interactive input. Stored values are unambiguous UTC moments.
- Gregorian/Jalali conversion, month names, digits and timezone handling live in the **application layer** (`tripcalendar.cpp`), never in the database.
- Interval boundaries use half-open `[start, end)` conventions where ranges are involved.
- `localTime(...)` uses `QDateTime::TransitionResolution::Reject`, so nonexistent or ambiguous local times (DST) return an empty string and the UI shows "Invalid or ambiguous local time".

### 5.3 Migrations at startup

`LedgerStore::open()`:
1. Ensures `AppDataLocation` exists, opens `RouteLedger.sqlite` with `QSQLITE_BUSY_TIMEOUT=3000`.
2. Verifies `foreign_keys` is on, reads `user_version`.
3. Runs pending migrations (001 → 002 → 003) inside a transaction, then commits.
4. On a fresh DB (`version == 0`), one-time imports any legacy `QSettings("Verya", "RouteLedger/layout")` `dynamic_layout` value into `ui_settings`.

If anything fails, the transaction rolls back and `initialized("{}", false)` is emitted; the UI shows "Could not open local storage."

---

## 6. JSON transfer

Document format: `{ "format": "RouteLedger", "version": 1, "schema": 3, "scope": <scope>, "tables": { ... } }`.

Scopes: `all`, `places`, `travel_activities`, `trips`, `trip_stops`, `ui_settings`.

- **Export**: reads a consistent snapshot inside a transaction (all rows including soft-deleted ones), writes via `QSaveFile` (or `content:` URIs on Android). Refuses to export over the live database file.
- **Import**: validates format/version/schema/scope and every row's shape and types; rejects unknown/missing columns or non-integer IDs. Then merges in a **single transaction**:
  - Names are compared after whitespace normalization, Unicode NFC and case folding (including duplicates inside the file).
  - For `places`/`travel_activities` duplicates, the user chooses **"Add another copy"** or **"Use existing"** (reuse prefers active rows, then lowest ID). Cancelling discards the whole pending import.
  - `trips` imports always append. `trip_stops` imports reuse a matching parent trip (by route, activity, times, deleted flag) or create one.
  - `ui_settings` merges by key with incoming values winning.
  - Foreign keys are remapped to the new IDs; invalid references or write errors roll back everything.

Import is **additive merge, not a replacement restore**.

---

## 7. UI structure (QML)

Rules (full detail in `docs/STRUCTURE.md`):

- `Main.qml` is the shell: header, current page, shared toast, theme instance, layout persistence.
- Pages go in `pages/`, reusable pieces in `components/`, theme in `theme/`.
- One `LedgerTheme` instance is created in the shell and passed down; light/dark use the same component tree.
- `themeMode` (`system`/`light`/`dark`) and `dateLanguage` (`fa`/`en`) persist in the `ui_settings` layout JSON. Only the changed field is updated and the full JSON is re-saved via `saveLayout`.
- Date language defaults to `fa` when the system locale starts with `fa`, otherwise `en`.
- All source strings are English and wrapped in `qsTr()`; translations belong in catalogs (not yet added).
- On Android, the back gesture walks back through editor → page → home before exiting (`Main.qml` `onClosing`).

Key components: `TripEditor` (create/edit trip, add/edit stop, finish arrival), `TripCalendar` (Gregorian/Jalali month grid + time spinboxes), `TripCard`, `SearchChoice` (searchable picker for place/activity), `PlaceEditor`/`PlaceCard`, `ActivityEditor`, `JsonTransfer`, `Toast`, `AppHeader`.

---

## 8. Build & run

> Per `docs/ROADMAP.md`, only the project owner runs builds on any platform; agents must not start builds/tests and should only describe steps or review logs.

### Desktop (Linux example)

```bash
cmake -S . -B build/desktop -DCMAKE_BUILD_TYPE=Release
cmake --build build/desktop
./build/desktop/"Route Ledger"     # binary name: "Route Ledger" (desktop), "RouteLedger" (Android)
```

Requirements: a Qt 6.10+ kit with the `Quick`, `QuickControls2`, `Sql`, `Positioning` modules and the QSQLITE driver.

### Android

Configure with a Qt for Android kit (e.g. `Qt 6.12.0 for Android arm64-v8a`) via Qt Creator or `qt-cmake`, then build/deploy the APK. Packaging uses `android/` (`AndroidManifest.xml`, `build.gradle`, `androiddeployqt`). App version name/code come from `version.txt` (`VERSION_CODE = major*10000 + minor*100 + patch`).

### Database location

`QStandardPaths::AppDataLocation/RouteLedger.sqlite` (organization `Verya`, app `RouteLedger`). On desktop this is typically `~/.local/share/Verya/RouteLedger/RouteLedger.sqlite` on Linux.

---

## 9. Notes for AI agents

- **Do not modify code or run builds without the owner's explicit permission** (see `docs/ROADMAP.md` §9). A request to inspect or plan is not permission to implement.
- **English-only source**: identifiers, strings and comments in C++, QML, Kotlin and build scripts. Persian UI text belongs in translation catalogs, never inline.
- **Never change the definitive decisions** in `docs/ROADMAP.md` §2 (UTC int64 seconds, soft delete, 3NF, migrations-only schema changes, JSON merge semantics) without a documented ADR.
- Schema changes: add a new `migrations/00N_*.sql`, bump `PRAGMA user_version`, register it in `CMakeLists.txt` resources, and update `included()`/`schema` version in `jsontransfer.cpp` if the transfer contract changes.
- Keep SQL out of QML; keep time conversion in C++; use parameterized queries and transactions.
- Report honestly: never claim a build/test passed unless it actually ran.

---

## 10. Known gaps / leftovers

- `android/src/org/verya/routeledger/` contains Kotlin code (`MainActivity`, `NotificationHelper`, `NotificationReceiver`, `TestBridge`) that appears carried over from another project (notifications, wake lock, echo cancellation). It is **not wired into RouteLedger's QML/C++** and can be treated as unused scaffolding unless intentionally adopted.
- `components/RouteExample.qml` is an unregistered design sample.
- `componnents/` is an empty typo directory.
- No tests, no translation catalogs, no expense/analytics features yet (tracked in `docs/ROADMAP.md`).
