# Study-box backend connection

## Supabase project

- Project: Study-box
- Project reference: `laeslalwipuoxftspcir`
- Region: `ap-south-1` (Mumbai)
- API URL: `https://laeslalwipuoxftspcir.supabase.co`
- Storage bucket: `study-box-files` (private; 50 MiB per object)
- Plan quote at creation: USD 0/month

The Flutter client uses the public publishable key. It is not a secret and is protected by database grants and RLS. Never add a Supabase secret/service-role key to Flutter, GitHub source, or an APK.

## Flutter configuration

The app initializes the Supabase Flutter SDK during startup. Override the defaults at build time when using another environment:

```sh
flutter pub get
flutter run \
  --dart-define=STUDY_BOX_SUPABASE_URL=https://laeslalwipuoxftspcir.supabase.co \
  --dart-define=STUDY_BOX_SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

## Database modules

The first schema contains profiles, user roles, Zulip account links, tasks, calendar events, exams, alerts, device tokens, file metadata, and notification delivery history.

All ten public tables have RLS enabled. User data is scoped to the signed-in user; admin access is based on the protected `user_roles` table. New signups receive the `user` role automatically. Admin role assignment and account provisioning must be performed by a trusted server-side Edge Function, never by a client-side insert into `user_roles`.

## Current implementation boundary

This commit initializes the Supabase client while preserving the existing Zulip messaging runtime. It does not yet replace Zulip authentication or implement the Study-box module screens. Zulip identity remains separate until the account-linking flow is implemented and tested.
