# Box — Expo Go rebuild

The previous Flutter/Zulip application code and its native build pipelines have been removed from this branch to prepare for a clean Expo Go rebuild.

## Preserved
- Supabase backend source: Edge Functions and SQL migrations under `supabase/`.
- Approved Box app icon: `assets/app-icons/box-app-icon.jpg`.
- Approved Box logo: `assets/images/box_logo.jpg`.

## Safety
This repository cleanup does not connect to, delete, reset, or modify the live Supabase project or its data. The SQL migration files are preserved unchanged.

## Next
Create the new Expo Go application from a clean React Native / Expo scaffold. Do not run database migrations as part of the client rebuild.
