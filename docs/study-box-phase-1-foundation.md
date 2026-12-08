# Study-box — Phase 1 Foundation

## Approved product decisions

- Product: Study-box, an integrated personal communication and productivity app.
- Client platforms: Android and iOS, retaining the existing Flutter/Dart foundation.
- Core modules: Chat, Tasks, Calendar, Exams, Alerts/Notifications, and Files.
- Account entry paths: self-service registration and administrator-created accounts.
- Initial operating scope: personal use. Do not introduce organization/tenant billing or institutional workflows in this phase.
- Preserve the existing Zulip-derived messaging functionality while separating Study-box product features from upstream chat internals.

## Repository baseline (2026-12-08)

- Repository: `khalidalbuhiri97-eng/Study-box`
- Default branch: `main`
- Existing app: Flutter/Dart Zulip mobile client.
- The current app uses Zulip's server API and account/API-key authentication.
- Existing dependencies include Drift/SQLite, Firebase Core/Messaging, file picking, and local notifications-related infrastructure.
- The repository does not currently provide a dedicated Study-box backend or data model for tasks, calendar events, exams, or files.
- The current package metadata and visible product identity still say `zulip` / `Zulip`; branding changes must be isolated and must not break platform identifiers or notification delivery.

## Architecture principles

1. **Keep chat stable:** preserve the existing Zulip API client, account handling, message sync, stream/topic semantics, and notification behavior.
2. **Feature boundaries:** implement each Study-box module behind its own domain/data/presentation boundaries. Do not place task or calendar logic inside chat models.
3. **Backend before shared data:** local Drift storage may support caching/offline UX, but shared tasks, calendars, exams, alerts, and files require an authenticated server API and durable server-side storage.
4. **No premature provider lock-in:** select the Study-box backend only after documenting data ownership, authentication, file storage, notification delivery, backups, and operating costs. Do not silently assume the existing Zulip server or a new Supabase project can serve as the complete application backend.
5. **Account paths:** support both self-registration and administrator-provisioned accounts through one account lifecycle and consistent authorization checks. Administrative creation must not grant broad access to personal data.
6. **Privacy and security:** enforce server-side authorization for every record and file; keep secrets out of the mobile app; use secure token storage; log security-relevant events without logging message/file contents.
7. **Mobile-first UX:** preserve Android/iOS support, support Arabic RTL and English LTR, and design navigation/forms for phone screens first.
8. **Compatibility:** keep changes additive and testable. Avoid mass renames or deleting upstream code before dependency and platform impact is understood.

## Phase 1 — Foundation (current)

### Work items
- Record the approved product scope and technical baseline.
- Establish an isolated implementation branch; do not commit directly to `main`.
- Map the current app entry points, navigation, account lifecycle, local database, notification system, and file handling.
- Define the Study-box module boundaries and shared entities.
- Define the backend contract required for cross-device synchronization.
- Establish quality gates: formatting, static analysis, unit tests, Android build, and iOS build.
- Keep existing chat behavior as a regression baseline.

### Exit criteria
- A reviewed architecture and module dependency map exists.
- Backend responsibilities and API boundaries are explicit.
- The initial navigation and branding migration can be implemented without changing Zulip protocol behavior.
- CI checks pass for the foundation changes.
- No production deployment or destructive migration occurs as part of this documentation-only foundation commit.

## Proposed module boundaries

| Module | Core records | Initial responsibilities |
|---|---|---|
| Chat | Existing Zulip messages, channels, topics, accounts | Preserve existing messaging and notification behavior |
| Tasks | Task, status, priority, due date, assignee/owner | Personal task lists, completion, reminders |
| Calendar | Event, start/end, recurrence, participants | Agenda and calendar views |
| Exams | Exam, subject, date/time, location, notes | Exam schedule and countdown/reminders |
| Alerts | Alert, trigger, delivery state, channel | In-app and push reminders |
| Files | File metadata, owner, storage key, access policy | Upload, browse, preview, download, sharing |

## Backend contract to settle before implementation

The server must provide:
- One identity/session model usable by both registration paths.
- Role-aware account provisioning and revocation.
- Per-user authorization and ownership for all personal records.
- CRUD APIs for tasks, calendar events, exams, alerts, and file metadata.
- Secure file upload/download using short-lived authorized URLs or equivalent.
- Server-side scheduling for reminders so they do not depend on the app remaining open.
- Pagination, filtering, timestamps/time-zone handling, and conflict-safe synchronization.
- Audit events and backup/restore procedures.

## Delivery sequence after Phase 1

- **Phase 2 — Product shell:** Study-box branding, navigation, shared design system, Arabic/English directionality, account entry flows.
- **Phase 3 — Backend and identity:** authenticated API, user provisioning, authorization, migrations, storage and reminder jobs.
- **Phase 4 — Productivity modules:** tasks, calendar, exams, alerts, and files with offline-aware synchronization.
- **Phase 5 — Integration and release:** end-to-end tests, accessibility, performance, Android/iOS release validation, deployment and operational monitoring.

## Explicit non-goals for Phase 1

- Do not replace the existing messaging backend.
- Do not remove Zulip functionality or rewrite its API client.
- Do not add organization/tenant management in the personal-use scope.
- Do not store secrets in the Flutter client.
- Do not deploy a production backend or migrate user data before the backend choice and migration plan are reviewed.
- Do not claim a Vercel production deployment for this Flutter mobile repository; hosting a web build, if later required, is a separate deployment decision.
