# LifeLink • Option C • Expo

Android Flutter app with the Step 6 Firebase configuration. See START-HERE.md for Windows instructions and a Roman Urdu walkthrough. Use trusted, email-verified test accounts and synthetic data only. This prototype does not contact emergency services.

## Demo features

- The previous splash, branding, verification, contacts, theme, Home and Profile are retained. Profile opens working Medical ID, selective QR, Personal safety, privacy, phone notifications and SMS language settings.
- The device stores one encrypted medical card per account using Android Keystore. The optional Android screen-lock prompt gates the card and the QR UI. It does not lock the entire app. A card remains after logout until removed or the app data is cleared. The QR is readable plain text. A recipient can retain what they scan.
- A personal check-in stores the local start and end times and mode. Android reminders are inexact, can be delayed, and do not automatically re-register after reboot. The in-app deadline is shown on return. Journey distance uses foreground readings on the safety screen, discards changes under 12 metres, and is an estimate. No automatic SOS or message is sent at expiry.
- An offline keyword helper suggests menu choices in English and Urdu (including Roman Urdu). It does not diagnose an injury, provide treatment or submit a request. SMS actions open a draft for review in Messages.
- Approved responders can accept nearby demo requests with a single-winner Firestore transaction. The original snapshot is private until acceptance. The requester can then opt in to replacing the pin about every 12 seconds on the foreground SOS screen. The current responder sees the latest confirmed reading and a handoff to Google Maps. An already-open external map is a snapshot. Leaving the screen stops new readings. Closing an alert deletes the saved location and timestamp from the alert and releases the job. Already viewed, cached, scanned or exported data cannot be recalled.
- Owner-only SOS history and separate current-session map and draft activity. Each Firestore list fetches up to 50 documents and sorts locally. The area search uses 0.02-degree grid cells plus adjacent cells. This is an approximate discovery filter and does not enforce physical proximity on the server. Offers can be accepted for 30 minutes. Old pending requests must still be cancelled.
- Verified members can post a predefined report with a coarse cell and timestamp. The feed shows nearby reports from the last 24 hours on refresh. A new post replaces the previous report by this account. Reports remain in Firestore until replaced or removed. Reports are unverified. An admin can moderate them and review applications. Keep privileged accounts under the project operator's control.
- Local phone alerts are optional. The Android FCM client and optional Node sender are included in sender/. Remote delivery needs separate operator setup, a trusted running service, working Firebase credentials and a live test. No credentials for that service are included. The app works without enabling remote push. Disable remote push to remove device registration. The area registration is used for a maximum of 30 minutes by this sender. An offline device cannot confirm deletion.

## Setup and validation

Publish the reviewed Step 7 firestore.rules in the intended project. Keep any custom rules. The app never publishes them. Existing user/responder roles remain valid. A trusted operator can set the admin role on a separate verified test account. The application cannot self-assign admin. The previous Android package ID is preserved. For distribution outside the expo, configure a proper release key and plan authorization, retention, operational monitoring and delivery verification.

From this root run flutter pub get, flutter analyze, flutter test and flutter test tool/render_preview_test.dart. The last command regenerates paired light and dark screens with synthetic fixtures. Build a local debug update with BUILD-LIFELINK.cmd or flutter build apk --debug. For a disposable Firestore simulator use project demo-lifelink on 127.0.0.1 port 8797. Run npm install --prefix tool/rules then node tool/rules/sos.test.mjs from this root. The suite resets only the demo emulator. Run node --test sender/policy.test.mjs for the isolated sender checks.

## Code guide

| Location | Purpose |
| --- | --- |
| lib/features/safety | Medical ID, QR, check-in, personal settings, shared pin and list providers |
| lib/features/sos and lib/features/responder | Request, incoming offers, live updates, acceptance, resolution and cancellation |
| lib/features/admin and lib/features/incidents | Role review and community reporting |
| lib/features/history | Private request history and local actions |
| lib/features/ai_assistant | Local keyword matcher |
| android/app/src/main/java/com/waleedahmed/lifelink | Flutter device channel, encrypted card, Android notifications and reminders |
| sender | Optional Firebase Admin SDK service for FCM |
| previews | App screens rendered in Flutter using test data |
