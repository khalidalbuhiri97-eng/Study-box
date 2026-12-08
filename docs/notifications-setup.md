# Box push notification setup

The database queue and the `notification-worker` Edge Function are deployed. Complete the provider setup before expecting phone notifications.

## 1. Firebase Android app

1. Create a dedicated Firebase project for Box (do not use the existing Zulip Firebase project).
2. Add an Android app using the exact applicationId `com.zulipmobile` from `android/app/build.gradle.kts`.
3. Copy the Firebase Android app's API key, App ID, sender ID, and project ID.
4. Enable the Firebase Cloud Messaging API for the project.
5. In Firebase Project Settings > Service accounts, generate a private service-account JSON key. The service account must belong to the same Firebase project used by the Android app.

The Box client initializes a separate named Firebase app using Dart compile-time values. This keeps the existing Zulip messaging notification configuration unchanged. Build with:

```sh
flutter build apk --release \\
  --dart-define=BOX_FIREBASE_API_KEY=YOUR_API_KEY \\
  --dart-define=BOX_FIREBASE_APP_ID=YOUR_ANDROID_APP_ID \\
  --dart-define=BOX_FIREBASE_SENDER_ID=YOUR_SENDER_ID \\
  --dart-define=BOX_FIREBASE_PROJECT_ID=YOUR_PROJECT_ID
```

Do not commit Firebase service-account credentials. The public Firebase app identifiers above are not private keys.

For GitHub Actions APK builds, add these repository Actions secrets so the generated APK is configured automatically:

- `BOX_FIREBASE_API_KEY`
- `BOX_FIREBASE_APP_ID`
- `BOX_FIREBASE_SENDER_ID`
- `BOX_FIREBASE_PROJECT_ID`

Do not commit the service-account JSON to Git.

## 2. Supabase Edge Function secret

In Supabase Dashboard > Edge Functions > Secrets, add:

- Name: `FCM_SERVICE_ACCOUNT_JSON`
- Value: the complete Firebase service-account JSON document.
- Name: `NOTIFICATION_WORKER_SECRET`
- Value: a new, long random secret used only by the scheduled worker.

The worker uses the server-side `SUPABASE_SERVICE_ROLE_KEY` environment variable provided by Supabase. Never place this key in the Flutter app.

## 3. Schedule the worker

After adding the Firebase secret, store the Supabase service-role key in Vault (do not put it in Git or Flutter):

```sql
select vault.create_secret('https://laeslalwipuoxftspcir.supabase.co', 'box_project_url');
select vault.create_secret('YOUR_SUPABASE_SERVICE_ROLE_KEY', 'box_worker_service_key');
select vault.create_secret('THE_SAME_RANDOM_WORKER_SECRET', 'box_notification_worker_secret');
```

Then schedule the Edge Function every minute:

```sql
select cron.schedule(
  'box-notification-worker',
  '* * * * *',
  $$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'box_project_url')
      || '/functions/v1/notification-worker',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'apikey', (select decrypted_secret from vault.decrypted_secrets where name = 'box_worker_service_key'),
      'x-worker-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'box_notification_worker_secret')
    ),
    body := jsonb_build_object('source', 'pg_cron')
  );
  $$
);
```

## 4. Device registration

The Android client initializes the dedicated Box Firebase app, requests notification permission, obtains the FCM token, and upserts it into `public.device_tokens` for the signed-in user. It refreshes the row when FCM rotates the token and sets `revoked_at` on sign-out. iOS delivery is not enabled in this phase.

## 5. Behavior

- Box alerts are stored in `public.alerts`.
- A database trigger creates a queued row in `public.notification_deliveries` for push alerts.
- The worker sends due alerts through Firebase Cloud Messaging.
- Delivery state is recorded as queued, processing, sent, or failed.
- Invalid device tokens are revoked.
- Scheduled delivery runs in UTC; each alert's `trigger_at` is stored as a timezone-aware timestamp. The app uses `Asia/Aden` when creating dates.
