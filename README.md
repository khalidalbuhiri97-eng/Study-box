# Box — Expo Go connection

This branch now contains a minimal Expo SDK 58 starter for verifying the Expo Go connection.

## Run locally
Requires Node.js 22.13+.

```bash
npm install
npx expo install --fix
npx expo-doctor
npx expo start --tunnel
```

Install Expo Go on Android, scan the QR code shown by Expo CLI, and keep the terminal/dev server running. The phone and computer do not need to share Wi-Fi when using the tunnel.

This starter is only a connectivity smoke test. The full Arabic RTL screens and Supabase Auth integration are not yet included in this commit. No Supabase database or migrations are changed.
