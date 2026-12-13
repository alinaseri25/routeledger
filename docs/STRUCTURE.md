# QML structure

- Keep `Main.qml` as the application shell. Compose the header, current page and shared toast here; connect their signals.
- Put each page in its own file under `pages/`. Put reusable UI elements, including headers, footers, cards and the toast, in separate files under `components/`.
- Keep theme definitions, semantic colors and appearance preferences in `theme/`. Create one theme instance in the shell and pass it to pages and components. Use the same component tree for light and dark modes.
- Use one non-modal toast for brief feedback on completed actions. Keep essential instructions and errors that require action visible in the page.
- Register QML files in the RouteLedger CMake module. Use English source strings with `qsTr()`; translations belong in translation catalogs.

## UI settings persistence

- Store persistent UI choices as one JSON document in the backend's `QSettings`. For example, `{"themeMode":"dark"}` records the user's selection. The theme definitions, colors, and rules remain in `theme/`; no separate JSON file is required.
- At startup, call `loadLayout()` once, parse the returned JSON, and apply the saved mode to the existing theme before showing the UI. If the mode is missing or invalid, keep the theme's default. Restoring a choice must not trigger a save.
- When the user switches themes, apply the new mode, update only `themeMode` in the current JSON object, and pass the complete serialized object to `saveLayout(jsonConfig)` to persist it in `QSettings`. Preserve other UI preferences in the same way.
