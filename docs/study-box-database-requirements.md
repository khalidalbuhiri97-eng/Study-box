# Study-box database requirements and proposed data model

Status: design proposal only. No Supabase project has been linked and no database has been created or modified.

## Recommendation

Use Supabase (PostgreSQL + Auth + private Storage + Edge Functions) for Study-box product data, subject to confirmation that the user wants a dedicated Study-box Supabase project. Keep the existing Zulip messaging server and its data separate during the first integration. Do not point Study-box at another application's Supabase project.

The Flutter app must use only the Supabase publishable key and the signed-in user's session. Never embed a service-role/secret key in the mobile app. Privileged account provisioning belongs in a server-side Edge Function.

## Identity and account model

- Supabase Auth is the identity provider for Study-box productivity modules.
- Support self-registration through the normal Auth signup flow.
- Support administrator-created accounts only through a protected server-side function using the Auth Admin API.
- Store application role in trusted server-controlled app metadata or a protected profile/role table; never trust editable user metadata for authorization.
- Keep an explicit account-link mapping between the Study-box identity and the existing Zulip account identity. Do not assume the two user IDs, email addresses, passwords, or sessions are interchangeable.
- Decide whether users will sign in once to both services (SSO/identity bridge) or whether the first release will have separate chat sign-in. Do not promise single sign-on until the Zulip server configuration and authentication mechanism are confirmed.

## Proposed tables

All user-owned records carry `user_id` referencing `auth.users(id)`, plus UUID primary key and `created_at` / `updated_at` timestamps.

| Table | Required fields | Purpose |
|---|---|---|
| profiles | user_id, display_name, locale, timezone | User preferences and profile |
| account_links | user_id, zulip_realm, zulip_user_id, link_status | Link Study-box identity to Zulip identity |
| tasks | user_id, title, description, status, priority, due_at, completed_at | Personal task tracking |
| calendar_events | user_id, title, description, starts_at, ends_at, timezone, recurrence_rule, location | Calendar and appointments |
| exams | user_id, title, subject, starts_at, ends_at, timezone, location, notes, status | Exam schedule and preparation |
| alerts | user_id, title, body, trigger_at, timezone, channel, status, related_type, related_id | Reminder definitions and delivery state |
| device_tokens | user_id, platform, token, last_seen_at, revoked_at | Push notification endpoints |
| files | user_id, bucket, object_path, original_name, mime_type, size_bytes, checksum, visibility | File metadata; bytes remain in Storage |
| notification_deliveries | user_id, alert_id, channel, status, attempted_at, delivered_at, error_code | Delivery audit without storing sensitive payloads |

Use foreign keys, indexes on `user_id`, due dates and event times, and constraints for valid status values and positive event durations. Add pagination-friendly indexes for common per-user lists. Use UTC timestamps for instants and retain an IANA timezone for display and recurrence calculations.

## Authorization and Row Level Security

- Enable RLS on every exposed public table.
- For normal user-owned tables, authenticated users may select/insert/update/delete only rows where `user_id = (select auth.uid())`.
- For UPDATE, include both `USING` and `WITH CHECK` ownership predicates so users cannot transfer records to another user.
- Account role changes and administrator account provisioning are never client-side table writes.
- Protect account_links and device_tokens so users can manage only their own records; privileged linking verification is server-side.
- notification_deliveries should be readable only by the owning user; writes should be performed by trusted server-side delivery logic.
- Avoid public Storage buckets for personal files. Use a private bucket and policies scoped to a user's own object path, with short-lived signed URLs for authorized access.
- Never authorize using user-editable JWT metadata. If trusted app metadata is used for admin checks, account for JWT refresh and revoke/refresh sessions when roles change.

## Storage

Create one private bucket named `study-box-files` initially. Store file bytes in Supabase Storage and only object paths/metadata in the `files` table. Define per-user size/type limits, file deletion behavior, signed download URL expiry, and backup/retention rules before release. Do not store file bytes as database blobs.

## Reminders and push

Push reminders must be scheduled server-side; they cannot depend on the mobile app remaining open. Use a scheduled worker/Edge Function and a durable due-alert query/queue. Record delivery attempts, retry transient failures, prevent duplicate sends with an idempotency key, and handle device token rotation. Configure Firebase/APNs credentials only in server-side secrets.

## Data lifecycle and operations

Before production:
- Enable backups and document restore testing and retention.
- Define deletion/export behavior for a user's account and files.
- Define conflict resolution and offline synchronization behavior.
- Use migrations tracked in the repository and test them against a disposable project first.
- Set database and Storage usage alerts/limits and review free-tier limits against expected use.
- Keep production and development environments separate.

## Decisions needed before provisioning

1. Confirm a dedicated Supabase project for Study-box (do not reuse an unrelated app's project).
2. Confirm whether chat and productivity modules use separate sign-ins initially or require a single sign-on bridge.
3. Confirm administrator scope: one owner/admin account who can create accounts, or multiple admins.
4. Confirm expected file storage size and whether files are personal-only or shareable.
5. Confirm push reminders should be enabled on Android and iOS.

## Safe implementation order

1. Create a dedicated development Supabase project.
2. Apply and verify schema + RLS policies.
3. Implement Auth registration and protected admin provisioning.
4. Implement account linking to Zulip.
5. Implement tasks, calendar, exams, alerts and private file storage.
6. Add push delivery, backups, monitoring and production environment only after tests pass.
