# AniLux 2.0 · Aurora Edition

Android uses 3.2.0+15 so it can update 3.1.0+14 with a compatible signing key. GitHub builds a debug ARM64 APK. Keep the original app installed until Android accepts the update and the library sync is complete. Different debug certificates cannot update one another. Never publish a keystore or password.

## Configuration

Use Flutter 3.32.8. Run `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub` and `flutter test --no-pub` from mobile. Database migrations are under supabase/migrations and should be applied once in chronological order. The Aurora migration was applied to the connected project. No production reset is needed.

Email sign-in uses Supabase. Google is gated by the GitHub repository variable `ANILUX_GOOGLE`. Keep it disabled until Supabase Google provider is enabled with the Google OAuth client ID and secret in the provider dashboard. Add the Supabase callback URL shown by the dashboard to Google's authorized redirects. Allow `io.anilux.mobile://auth/` and `io.anilux.mobile://recovery/` as Supabase app redirects. Set the repository variable to true and run the Android workflow after testing the redirects. Never put the OAuth secret in GitHub source or a Dart define.

## Operations

The server stores chat, publications and replies in ani_posts. Private server functions enforce access checks. The only realtime publication added is ani_signal, a revision counter with no message text or participant data. The app reads the signed-in member's filtered list via RPC. Report flags are in ani_feedback. Only authorized administrators should assign the boolean ani_moderator claim in app_metadata. Refresh the session after changes. Review flags via the database dashboard. A moderator can hide a visible post through its menu. Hiding keeps the underlying data for review. A block applies across social feeds. There is no automated abuse classifier.

Reading and viewing lists use the existing owner-only ani_sync table. The client stores lists per account. Offline changes to the same list on different devices can conflict. CBZ files stay on the device. Import the same archive on another device to resume. Page numbers and book metadata are synced. MangaDex results use the safe rating, with official publisher links where available. Reader files must be lawfully obtained. Chapter and episode updates are checked inside the app. No external push provider is configured.

The project uses no paid add-ons. Monitor free-tier bandwidth, auth email quotas, database size and realtime usage in Supabase. The Android emulator smoke run checks process survival and Flutter error logs. Widget tests separately check navigation labels, API failures and reader logic.
