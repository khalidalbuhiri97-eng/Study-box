# Box backend connection

## Existing Supabase project

- Product: Box
- Supabase project reference: `laeslalwipuoxftspcir`
- API URL: `https://laeslalwipuoxftspcir.supabase.co`
- Storage bucket: `study-box-files` (private)

The Flutter client uses the public publishable key. It is not a secret and is protected by database grants and RLS. Never add a Supabase secret/service-role key to Flutter, GitHub source, or an APK.

## Flutter configuration

The app initializes the Supabase Flutter SDK during startup. Override defaults at build time when using another environment:

```sh
flutter pub get
flutter run \
  --dart-define=STUDY_BOX_SUPABASE_URL=https://laeslalwipuoxftspcir.supabase.co \
  --dart-define=STUDY_BOX_SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

## Database modules

The existing database contains profiles, user roles, legacy account-link metadata, tasks, calendar events, exams, alerts, device tokens, file metadata, and notification delivery history. Existing rows and tables are retained; this Flutter rebuild does not reset or migrate the Supabase project.

All user-facing data access is scoped through Supabase RLS. New signups receive the default user role. Admin role assignment and account provisioning must be performed by a trusted server-side Edge Function, never by a client-side insert into `user_roles`.

## Messaging and notifications

Box messaging uses its own Flutter interface and Supabase-backed conversations. The app does not embed or depend on a third-party branded messaging client. Push delivery is handled separately by the Supabase notification worker and Firebase Cloud Messaging configuration.
