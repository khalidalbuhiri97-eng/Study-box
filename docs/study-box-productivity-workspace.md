# Box communication and productivity workspace

Box is a general-purpose messaging and organization app built with native Flutter/Dart screens.

## Main areas

- **Chat:** Box conversations and direct/group messaging.
- **Tasks:** create, list, prioritize, complete, and delete personal tasks.
- **Calendar:** create and list personal appointments and events.
- **Exams:** schedule exams with subject, notes, date and time as an optional study tool.
- **Alerts:** create in-app reminders with scheduled trigger timestamps.
- **Files:** upload, list, open via short-lived signed URL, and delete private files in the `study-box-files` bucket.

Productivity records are scoped to the signed-in user's Supabase identity. Database RLS remains the authorization boundary. The app never uses a service-role key.

## Authentication and administrators

The workspace provides Supabase email/password sign-in and self-registration. If email confirmation is enabled in Supabase Auth, new users must confirm their address before signing in.

An account with the `admin` role can provision user or admin accounts through the protected `admin-provision-user` Edge Function. The first administrator requires a one-time bootstrap after registration; never grant this role from the mobile client.

## Current boundaries

- The app's chat UI and messaging data are Box-owned Flutter/Supabase components; no external branded chat client is embedded.
- Push delivery depends on the separately configured Firebase Cloud Messaging worker and registered device tokens.
- The files screen currently opens private files through short-lived signed URLs; richer previews can be added later.
- The screens are Arabic-first; full English localization remains separate work.
- A successful CI build and Shorebird preflight are required before production release.

## First administrator bootstrap

After the intended first administrator signs up, run this once in the Supabase SQL editor, replacing the email with that account's exact email:

```sql
insert into public.user_roles (user_id, role)
select id, 'admin'
from auth.users
where lower(email) = lower('FIRST_ADMIN_EMAIL')
on conflict (user_id, role) do nothing;
```

Never put a service-role key in Flutter or the repository.
