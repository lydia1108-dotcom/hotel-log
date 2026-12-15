# Hotel Room Booking & Housekeeping Log (TPRG343)

Flutter app with a local SQLite database (sqflite).

Screens: Rooms, Bookings, Housekeeping log (bottom navigation) plus an add/edit form for each.
CRUD on all three tables, form validation, double-booking check, delete confirmation, error handling.

## Build the APK on your laptop (Windows)
    cd hotel_log
    flutter create --platforms=android --project-name hotel_log --org com.example .
    flutter pub get
    flutter run                      # phone via USB (USB debugging on) or emulator
    flutter build apk --release      # APK: build\app\outputs\flutter-apk\app-release.apk

## Build the APK in the cloud (no Android SDK needed)
1. Create a GitHub repo, upload this folder's contents, push to `main`.
2. Open the repo's Actions tab and wait for "Build APK" to finish (about 5-8 minutes).
3. On your phone, open the repo's Releases page and tap app-release.apk to download and install.
   (Allow "Install unknown apps" for your browser when asked.)

## Attribution (libraries used)
- Flutter / Dart (Google, BSD-3-Clause), sqflite (Tekartik, BSD-2-Clause),
  path (Dart team, BSD-3-Clause), intl (Dart team, BSD-3-Clause)
- All guest data is stored only on the device; the app has no internet permission.
