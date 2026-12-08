# Box push notification setup

The database queue and the `notification-worker` Edge Function are deployed. Complete the provider setup before expecting phone notifications.

## 1. Firebase Android app

1. Create or select a Firebase project.
2. Add an Android app using the exact applicationId in `android/app/build.gradle.kts`.
3. Download `google-services.json` and place it at `android/app/google-services.json`.
4. Enable Firebase Cloud Messaging.
5. In Firebase Project Settings > Service accounts, generate a private service-account JSON key.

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

The mobile client must initialize Firebase Messaging, request Android notification permission, obtain the FCM token, and upsert it into `public.device_tokens` for the signed-in user. It must refresh the row when FCM rotates the token and set `revoked_at` on sign-out. This client integration requires the Firebase Android configuration from step 1.

## 5. Behavior

- Box alerts are stored in `public.alerts`.
- A database trigger creates a queued row in `public.notification_deliveries` for push alerts.
- The worker sends due alerts through Firebase Cloud Messaging.
- Delivery state is recorded as queued, processing, sent, or failed.
- Invalid device tokens are revoked.
- Scheduled delivery runs in UTC; each alert's `trigger_at` is stored as a timezone-aware timestamp. The app uses `Asia/Aden` when creating dates.
