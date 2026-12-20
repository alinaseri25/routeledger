# QML structure

- Keep `Main.qml` as the application shell. Compose the header, current page and shared toast here; connect their signals.
- Put each page in its own file under `pages/`. Put reusable UI elements, including headers, footers, cards and the toast, in separate files under `components/`.
- Keep theme definitions, semantic colors and appearance preferences in `theme/`. Create one theme instance in the shell and pass it to pages and components. Use the same component tree for light and dark modes.
- Use one non-modal toast for brief feedback on completed actions. Keep essential instructions and errors that require action visible in the page.
- Register QML files in the RouteLedger CMake module. Use English source strings with `qsTr()`; translations belong in translation catalogs.

## UI settings persistence

- Store persistent UI choices as one JSON document in the SQLite `ui_settings` table. Import the previous QSettings layout once when creating the database. Theme definitions remain in `theme/`.
- At startup, call `loadLayout()` once, wait for `layoutLoaded(json, ready)`, and apply the saved mode before showing the UI. Fall back to the default without saving.
- Update only the changed field and pass the complete JSON object to `saveLayout(jsonConfig)`.

## JSON transfer

The backend exports a RouteLedger JSON document with version 1, schema 3, scope and tables. Scope is a table name or `all`. All rows, including soft-deleted records, retain their timestamps. Trip exports carry referenced catalog records; stop exports also carry parent trips. Use the database scope for a complete snapshot including settings.

Import requires the matching scope. Names are compared after whitespace normalization, Unicode NFC and case folding, including duplicates within a file. For places and activities, choose another copy or reuse the existing record (active first, then lowest ID). Cancel discards the entire pending import. Trip imports always append. Stop-only imports reuse a matching parent by route, initial activity, times and deletion flag, or create one. Settings merge by key with incoming values taking precedence. Foreign keys are remapped; invalid references or write failures roll back the transaction. Importing a snapshot is additive, not a replacement restore.

## Local database

Schema version 3 adds trips and intermediate stops. A trip stores its origin, destination, departure activity and UTC departure second. Arrival remains null until explicitly set. Each stop records the place, UTC second and activity starting there. Order equal timestamps by stop ID. Editing must preserve the time range. Deleting a trip also soft-deletes its stops in the same transaction. Historical references survive catalog removal.

The home page calls `loadTrips()` and `changeTrip(action, data)` through the backend. The storage thread signals `tripsLoaded` and `tripChanged`. Keep editors alive while visiting either catalog and refresh the choices on return. Store the date language in `dateLanguage` in the existing layout JSON.

Schema version 2 adds `travel_activities` via `migrations/002_travel_activities.sql`. Each activity has a stable ID, required name, optional description and 64-bit UTC Unix seconds for creation and last modification. Removal sets `deleted=1` and updates the modification time. Use `searchActivities(term)` to retrieve active entries by name or description, and `saveActivity(record)` or `removeActivity(id)` to manage them. Results arrive through `activitiesLoaded` and `activityChanged`.

The storage thread owns one SQLite connection at `AppDataLocation/RouteLedger.sqlite`. Schema version 1 is defined by `migrations/001_initial.sql`. Places share one list for origins, destinations and intermediate stops. Only the name is required. Coordinates are optional as a pair. Creation and modification times are 64-bit UTC Unix seconds. Removal sets `deleted=1` and updates the modification time. Searches match literal substrings of active names and addresses.
