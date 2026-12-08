# Study-box productivity workspace

This phase adds a Flutter entry point from the existing Zulip-derived main menu to the Study-box personal workspace.

## Available modules

- **Chat:** the existing Zulip messaging client is preserved and remains available from the app's normal messaging flow.
- **Tasks:** create, list, prioritize, complete, and delete personal tasks.
- **Calendar:** create and list personal appointments/events.
- **Exams:** schedule exams with subject, notes, date and time; mark them complete.
- **Alerts:** create and list in-app alert records with a scheduled trigger timestamp.
- **Files:** upload, list, open via short-lived signed URL, and delete private files in the `study-box-files` bucket. The UI enforces the 50 MiB per-file limit.

All productivity records are written to the signed-in user's rows in Supabase. The database RLS policies remain the authorization boundary. The app never uses a service-role key.

## Authentication and administrators

The workspace provides Supabase email/password sign-in and self-registration. If email confirmation is enabled in Supabase Auth, new users must confirm their address before signing in.

An account with the `admin` role sees the administrator action in the workspace toolbar and can provision user or admin accounts through the protected `admin-provision-user` Edge Function. The first administrator still needs a one-time bootstrap after their self-registration; do not grant the role from the mobile client.

## Current limitations to close before production

- The existing Zulip chat identity is not yet linked automatically to the Supabase identity; messaging remains the original Zulip account flow.
- Alert rows are saved as in-app reminders, but background push delivery/scheduling and device-token registration are not yet implemented.
- The files screen currently displays a short-lived signed URL for opening; richer in-app previews/download handling can be added next.
- The screens in this phase are Arabic-first; full English localization and UI polish remain.
- Android CI and analyzer results must pass before treating an APK as release-ready.

## First administrator bootstrap

After the first intended administrator signs up, run this once in the Supabase SQL editor, replacing the email with that account's exact email:

```sql
insert into public.user_roles (user_id, role)
select id, 'admin'
from auth.users
where lower(email) = lower('FIRST_ADMIN_EMAIL')
on conflict (user_id, role) do nothing;
```

Never put a service-role key in Flutter or the repository.
