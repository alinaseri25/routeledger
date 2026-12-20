RouteLedger — Project Roadmap
A collaborative working document for human developers and AI agents. This document serves as the reference for definitive decisions, target architecture, execution order, and definition of done.
Status: Initial planning baseline; existing files and code in the workspace were not available for review. Items not yet decided are marked with "Decision needed" and should not be silently guessed.
1. Product Goal
RouteLedger is a local application for desktop and Android for recording and reviewing trips and related expenses, and analyzing the recorded data. Implementation priorities:
Reliable and searchable data logging with local SQLite storage.
Qt Quick/QML interfaces suited to desktop and Android.
Normalized and maintainable data model.
Meaningful reports and analysis based on valid data.
Proper time and date management independent of local display.
Version 1 Scope: Both desktop and Android releases are required. Each installation serves one user and stores data in a local SQLite database. Cloud sync, user accounts/login, multi-user support, and server-side service are out of the approved scope unless explicitly added later.
2. Definitive Decisions
TopicDecisionLanguageC++20User InterfaceQt 6 and Qt Quick/QMLDatabaseLocal SQLiteBuild SystemCMakeTime StorageInteger int64, seconds from Unix epoch in UTCDatabase Derived ColumnsUse generated columns for derived values that are definitively and stably defined in SQLLocal Date and CalendarConversion, local display, and Jalali handled in the application layer; stored reference time remains UTCRelational Design3NF schema; avoid unjustified data duplication and define explicit relations/constraintsAnalysisSupport for views and analytical reports, with testable logic and a clear boundary between query and UI
Time and Date Contract
All persistent times in the database are in UTC and stored using the SQLite INTEGER type and int64 convention.
The unit of time is seconds; milliseconds or microseconds must not be introduced into time columns without documented revision of this decision.
The device timezone is used solely for display and interactive input; the stored value must be an unambiguous UTC moment.
Gregorian/Jalali dates, formatting, month names, local numbers, and timezone conversion are handled in the application layer. Do not convert local formatting into persistent text in the database.
Keep interval boundary conventions uniform; preferably use half-open intervals [start, end) to avoid recounting consecutive boundaries.
When converting local input to UTC, daylight saving time / timezone ambiguities must be managed in the input layer.
Generated Columns Contract
Generated columns should only be used for derived values whose input function is restricted to the same row and which update automatically when base data changes.
Target SQLite version and its support for the required feature must be fixed in configuration and documentation.
Do not rely on generated columns for timezone logic, Jalali, current time, or values dependent on external state.
Indexing generated columns should only be done after evaluating actual queries and reviewing SQLite limitations.
3. Architecture Principles
Layers and Dependencies
QML / Presentation — Pages, visual components, interactions, and view state.
Application / Use cases — Application commands and queries, input validation, local date conversion, and operation coordination.
Domain — Business types and rules independent of QML and SQLite.
Infrastructure — SQLite connection, migrations, repository implementations, and data access.
Permitted dependencies flow from UI to application, and from application to domain/infrastructure contracts. Do not place SQL logic and storage details in QML. Domain must not depend on Qt Quick or the database schema. If using Qt Core in boundary types is necessary, keep its boundary small and clear.
C++ and QML Integration
C++ owns the persistent data model, use cases, database access, and rules that must remain consistent across views.
QML is responsible for layout, rendering, and interface interaction.
QML models/objects should use small, explicit APIs; direct SQL access from QML is forbidden.
Do not execute heavy operations or I/O on the UI thread. SQLite connection ownership and Qt models must be compatible with their respective threads.
Convey errors in a way understandable to the UI and loggable; do not expose sensitive details or unnecessary local paths to the user.
Proposed Repository Structure
RouteLedger/
├── CMakeLists.txt
├── CMakePresets.json                 # If required by the team
├── README.md
├── docs/
│   ├── ROADMAP.md                    # Or link to this document
│   ├── architecture.md
│   └── data-model.md
├── src/
│   ├── app/                          # App initialization and composition root
│   ├── domain/                       # Business types and rules
│   ├── application/                  # Use cases and repository contracts
│   ├── infrastructure/sqlite/        # Connection, migrations, repositories
│   └── ui/                           # C++ Qt/QML bridge
├── qml/                              # Qt Quick pages and components
├── resources/                        # App resources and translations
├── migrations/                       # Versioned migrations
└── tests/
    ├── unit/
    ├── integration/
    └── ui/                           # If UI testing tool is chosen
```This layout is a suggestion; before creating parallel folders, examine the existing repository structure and preserve its established pattern.

## 4. Data Model and SQLite

### Schema Rules

- Users manage reusable travel activities such as walking, waiting for a bus, or driving. Future trip legs should reference their stable IDs. Deleted activities remain available for historical references but are excluded from new selections.

- Use one SQLite database in writable application storage for all persistent data, including UI preferences. Places are shared across origins, destinations and stops. Place deletion always sets `deleted=1` without removing the row. See [storage and schema](STRUCTURE.md#local-database).

- Keep the schema in 3NF: store each fact in its proper place, remove unjustified partial/transitive dependencies, and specify relationships with keys.
- Core entities, exact column names, and final relationships still require domain approval. Stabilize entities based on actual product terminology; the following names are merely for review: trip/route, expense, category, currency, or transport mode.
- Have a clear primary key, type, and nullability for every table. Define foreign keys for relationships and ensure the execution of `PRAGMA foreign_keys = ON` on every SQLite connection.
- Use `CHECK`, `UNIQUE`, and `NOT NULL` for rules that the database can enforce. Multi-table rules should be implemented in the application or transaction layer.
- Do not store money with a floating-point representation. Determine the unit and precision before designing the amount column, and use the correct value in the smallest currency unit or an appropriate precise representation.
- If deleted data must remain recoverable/analyzable, a soft or hard delete policy must be chosen consciously. Do not apply cascading deletes without an explicit decision.
- Choose column and table names uniformly, explicitly, and free of names dependent on reserved words.

### Migration and Durability

- All schema changes must be performed with sequential, versioned migrations; do not edit an applied migration, create a new one.
- The schema version must be recorded in the database, and the application must execute necessary migrations within a transaction upon startup.
- Define the data migration path and failure/rollback behavior prior to destructive changes.
- The application must report locked file paths, invalid paths, full disks, DB corruption, and migration failures in a controlled manner.
- Input data must be stored using prepared statements; queries must not be constructed by concatenating input strings.
- A later milestone must support creating and restoring a consistent database backup and moving the database between installations, including desktop to Android and Android to desktop. The format, workflow, and supported schema versions remain open. Copying a database file during active writes does not guarantee a valid backup.

## 5. Analysis and Reports

Analyses must rely on defined queries and valid raw data; keep computational logic separate from QML components.

Staged analytical capabilities for review and implementation:

- Expense total and trend over a selected time range.
- Expense grouping by category, local month/year, or other approved dimensions.
- Range comparison and displaying record counts alongside totals.
- Filtering by range, category, and domain attributes that are finalized after the schema decision.
- Report output should be added only after determining product requirements and output formats.

For time-based reports, moments must be converted from UTC to the selected/local time zone, and day/month boundaries for the display calendar must be calculated in the application. The query must receive the appropriate UTC range so that local month reports are not corrupted by time zone or calendar changes. Specify whether reports are based on the device's current time zone or a fixed user time zone; this item **requires a decision**.

Guide optimization with realistic sample data and `EXPLAIN QUERY PLAN`. Define initial indexes for foreign keys and approved filter/sorting patterns; avoid speculative indexing.

## 6. User Experience and Localization

- The interface must be built with Qt Quick/QML, defining common components for forms, error messages, empty states, and loading.
- Jalali dates must be displayed locally in the UI; storing Shamsi dates as strings as a time reference is not permitted.
- Observe the separation of UI texts from QML code from the beginning to make adding Persian/English translations easy.
- RTL support, Persian/Latin numbers, currency formats, and calendars must be explicitly designed and reviewed; the default language/format selection and user preferences still require decisions.
- Review accessibility, resizable window dimensions, error clarity, and keyboard navigation on every page.

## 7. Stages and Exit Criteria

The order of stages intentionally respects dependencies. Each stage is not considered complete until its exit criteria are documented and reviewed.

### Stage 0 — Domain Stabilization and Open Decisions

**Tasks**
- Review the repository, tools, and target platforms.
- Define domain terminology, core user flows, and data to be recorded.
- Determine policies for report time zones, money/currency, deletion, and backups.
- Record decisions in the README or short ADRs.

**Exit Criteria**
- The scope of the first version and out-of-scope items are clear.
- Entities, required fields, and core rules are documented with examples.
- Target platforms and the minimum supported Qt/SQLite versions are determined.

### Stage 1 — Build Skeleton and Setup

**Tasks**
- Create/organize CMake with the required C++20 and Qt 6 standards.
- Build the base executable, load QML, and inject boundary objects.
- Register formatting, logging, and translation rules, and configure the build for development.

**Exit Criteria**
- Configuration and clean build are performed on target platforms.
- The application opens and displays a base QML page.
- Qt dependencies and minimum versions are documented.

### Stage 2 — Database Infrastructure and Time Contract**Exit Criteria**
- Configuration and clean build are performed on target platforms.
- The application opens and displays a basic QML page.
- Qt dependencies and minimum versions are documented.

### Phase 2 — Database Infrastructure and Time Contract

**Tasks**
- Determine the database path and connection lifecycle.
- Set up SQLite, foreign keys, schema version, and the initial migration.
- Add UTC time type/utility with `int64` seconds and boundary conversions.
- Build migration, constraint, and time round-trip tests.

**Exit Criteria**
- The DB is freshly created, and the migration is repeatable/detectable.
- Foreign keys are active and verifiable on every connection.
- UTC instances at epoch boundaries, ranges, and local conversions have been tested without loss of precision.

### Phase 3 — Domain Schema and Basic Operations

**Tasks**
- Stabilize the 3NF normalized schema with appropriate keys, constraints, and generated columns.
- Implement SQLite repositories and approved create, read, update, and delete/archive use cases.
- Error and transaction management for multi-step operations.

**Exit Criteria**
- The schema is documented with a diagram or relationship table.
- Fresh-install and upgrade migrations execute successfully.
- Basic operations are covered by integration tests and invalid input handling.

### Phase 4 — Core UI Flows

Approved trip entry and arrival flow:

1. Record the main origin and destination. For each event, enter its time, its location or a short description, and the activity beginning there. A leg runs between consecutive events; its duration comes from their timestamps. Arrival ends the last leg.
2. Record any itemized expenses against the leg where they occurred. A free leg needs no expense entry.
3. When the user checks “Arrived at destination”, show the subtotal of all leg expenses, including zero if none were recorded. Then allow an optional additional amount for costs not already entered.
4. Show the final trip cost as the itemized subtotal plus the additional amount (zero if left blank). For example, two 3,000-toman fares with no extra total 6,000 toman. A car trip with no itemized expenses and 20,000 toman entered at arrival totals 20,000 toman.

**Tasks**
- Build the app shell and navigation routes.
- Implement the approved create/edit form, list, details, and search/filter views.
- Connect QML to use cases via lightweight C++ bridges.
- Manage empty states, errors, operation confirmations, and understandable validation.

**Exit Criteria**
- The user can complete the main flow from data entry to viewing.
- Application restart preserves saved data.
- The interface does not freeze during database operations.

### Phase 5 — Local Date and Jalali

**Tasks**
- The trip picker uses Qt's Gregorian and Jalali calendars for month lengths, localized names and conversions in both directions. This avoids passing invalid month indices to the existing JalaliDate library. Reject ambiguous or nonexistent local input times and persist only UTC seconds.
- Add local date input/display in forms and filters.
- Review locale, RTL, digits, and day/month boundaries.

**Exit Criteria**
- Time in the DB remains correct UTC, and the UI displays local dates consistently.
- Conversions are tested for leap years, midnight boundaries, timezone changes, and empty ranges.
- Range queries use the UTC range corresponding to the selected calendar.

### Phase 6 — Analytics and Reporting

**Tasks**
- Define the meaning of each metric and its query.
- Build the analytical view/reporting service without mixing logic into QML.
- Build charts/summaries and time filters with clear text regarding the timezone.
- Measure performance and add justified indexes.

**Exit Criteria**
- Report results match independent calculations for small datasets and boundary data.
- Time ranges, calendars, and deletion rules are documented in the reports.
- Main queries are acceptable at the target volume.

### Phase 7 — Hardening, Packaging, and Initial Release

**Tasks**
- Handle corrupted/locked DB files, migration failures, and insufficient space.
- Implement backup, restore, and database transfer in the planned later milestone. Verify that a backup made on each platform restores on the other with the same trips, expenses, and timestamps. Data retention policy remains open.
- Package for target platforms, including icons/metadata and versioning.
- Provide installation, quick start, and troubleshooting guides.

**Exit Criteria**
- The release build is installable and runnable on each target platform.
- Upgrading from the previous version and recovering approved scenarios have been verified.
- Known limitations and issue reporting methods are logged.

## 8. Quality and Review

- Use separate CMake targets for apps, libraries, and tests; configure settings and dependencies as target-scoped.
- Fix important warnings and avoid dangerous implicit casts for time/amounts.
- Consider unit tests for domain rules and date conversions; integration tests for SQLite, migrations, and repositories; and UI checks for critical flows.
- Tests must independently create temporary DBs and not touch real user data.
- Before merging, builds and relevant tests must be executed; the exact execution method should be included in the README.
- Schema changes, time contracts, generated columns, or C++/QML APIs must be documented in the same change.
- Logs should be sufficient for debugging, but must not unnecessarily log personal user input.

## 9. AI Agents and Developers Guide

**Rule 1 — English-only source.** Use English for all identifiers, source strings, and code comments in every language, including C++, QML, Kotlin, and build scripts. Put Persian UI translations in translation catalogs, never inline in source code.

Follow [QML structure](STRUCTURE.md) for the application shell, pages, components, themes, and toast.

The project owner writes the code by default. Agents must obtain the owner's explicit permission before changing any code and may edit only the parts the owner specifies. A roadmap task or a request to inspect code does not grant permission to implement it. If an agent finds a problem outside the requested edits, report it to the owner and leave the code unchanged.

Only the project owner runs builds on any platform. Agents must not start builds, directly or through tests, packaging, or other tools. They may describe build steps and review logs supplied by the owner.

### Before Making Changes

1. First read the existing README, CMake, migrations, schema, tests, and QML; this roadmap alone does not replace code inspection.
2. Check the git status and current architectural patterns. Before adding files or dependencies, look for existing equivalents.
3. Break the goal down into a small, reviewable change and identify the affected files.
4. Do not change the definitive decisions of Section 2 without a documented reason. Log domain conflicts or ambiguities as questions/ADRs.

### During Changes

- Follow C++20, Qt 6, and the project's existing CMake; do not upgrade versions or dependencies without a reason.
- Do not put business logic/SQL in QML or leak date conversions into database storage.
- Always convert any time to the `int64` UTC seconds contract; keep the unit clear in names/types/APIs.
- Schema changes must only be done with new migrations, necessary constraints, and test coverage.
- Use generated columns for simple stable derivations and keep them compatible with the target SQLite version.
- Use parameterized queries and transactions appropriate for the operations.
- Keep the UI responsive on a single thread and respect thread affinity for connections/models.
- Keep changes focused; do not bundle unrelated refactoring, large generated files, or repository-wide formatting.### After the Change

- Leave the build and any tests that trigger a build to the owner. Report which checks were performed and which build results, if any, the owner provided.
- For migrations, test both a fresh database and an upgrade from the previous schema.
- For time-related logic, check UTC/timezone boundaries and half-open intervals.
- Update documentation, roadmap, and ADRs if any decision or feature changes.
- In your handoff, write: what change was made, which files were modified, what was tested, what was not executed, and what decisions are still open.
- Never report any build or test result as successful if it was not actually executed.

## 10. Open Decisions to be Recorded

| Topic | Status / Required Action |
|---|---|
| Release platforms | Desktop and Android are confirmed for v1; desktop operating systems and minimum supported OS versions remain open |
| Minimum Qt 6 and SQLite version | Needs determination and stabilization in CI/README |
| Final entities and fields | Requires RouteLedger's actual terminology and workflows |
| Currency, multi-currency, and amount precision | Requires a decision prior to the expense schema |
| Report timezone | Device timezone or fixed user preference; needs a decision |
| Backup, restore, and database transfer | Required later; format, compatibility policy, and user workflow remain open |
| Hard delete, soft delete, and retention | Needs a decision based on recovery and reporting requirements |
| Default language/locale and user preferences | Needs a decision; Jalali in the application layer is definite |
| V1 charts and metrics | To be prioritized after defining primary product analytical questions |
| Release packaging / auto-update | Installable desktop and Android releases are required; auto-update remains out of scope |

For any decision that affects stored data or version compatibility, record a short ADR: Context, Options, Decision, Consequences, and Date. Update this roadmap as phases are completed, documenting finished items with the date/change link.

## 11. General Definition of "Release Ready"

- The agreed-upon core flows for creation, editing, review, and analysis work in the target version.
- Data is stored in SQLite with a versioned schema and reliable migration.
- Time in the database is `int64` UTC seconds, and Jalali/local display is handled in the application layer.
- 3NF rules, generated columns, and queries are documented and verified with appropriate tests.
- The Qt Quick/QML interface handles errors and empty states, and remains responsive during I/O operations.
- The release build, build/test commands, limitations, and approved backup method are documented.

---

**Document Maintenance:** Any change to definitive decisions must be reflected simultaneously in this file and, if necessary, in the relevant ADRs and migrations. This document is a roadmap; the schema and executable code are the source of truth for the application's actual behavior.
