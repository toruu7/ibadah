# Ibadah

Prayer times, on-time prayer alerts, a Qibla compass and a daily hadith for Android.
Open source, no ads, no accounts, no tracking. Installed from GitHub Releases.

<p align="center">
  <img src="docs/screenshots/home.png" width="260" alt="Home: current prayer, next prayer and countdown, daily hadith">
  &nbsp;
  <img src="docs/screenshots/qibla.png" width="260" alt="Qibla compass with bearing and distance to Makkah">
</p>

## Features

- **Prayer times** for Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha and Qiyam (last third
  of the night). Muslim World League method, Shafi Asr, "seventh of the night" rule
  for high latitudes.
- **Alerts that arrive on time.** Each alert is an exact alarm booked up to 30 days
  ahead. They survive reboots and app updates. Each prayer can be switched on or off,
  set to sound, vibrate only or silent, with an optional reminder 5 to 30 minutes
  before.
- **Adjust times** by a few minutes per prayer to match your local mosque, and shift
  the Hijri date by up to two days to match local moon sighting.
- **Ramadan mode.** Suhoor-end (with Imsak) and Iftar times with a countdown on the
  home screen, and an optional Suhoor wake-up alarm before Fajr.
- **Monthly timetable**, shareable as an image or a PDF.
- **English and Bangla**, including alerts, the widget and the daily hadith.
- **Location** from the phone while the app is open, or a city chosen by hand. Location
  is never read in the background.
- **Home-screen widgets**: a 2×2 one with the next two prayers and a live countdown,
  and a one-row one.
- **Qibla compass** with bearing and distance to Makkah.
- **Daily hadith** from an-Nawawi's Forty Hadith, downloaded once and kept offline.
- **Light on battery.** No background service and no periodic jobs. Timers and the
  compass run only while their screen is visible. The widget redraws once per prayer.
- Light and dark themes, four colour schemes.

## Install

1. Download the latest APK from
   [Releases](https://github.com/toruu7/ibadah/releases/latest):
   `ibadah-<version>-arm64.apk` for almost any phone from 2017 on, or the larger
   `ibadah-<version>.apk` if that one doesn't install.
2. Open it on your phone and allow installing from your browser or file manager.
3. Follow the setup: location, notifications, exact alarms and battery.

Requires Android 7.0 or newer.

### Upgrading from 2.x

Version 3 has a new app ID (`com.toru.ibadah`), so it installs **next to** the old
app instead of replacing it. **Uninstall the old app** (package `com.example.ibadah_v2`),
otherwise its old alerts keep firing alongside the new ones.

## If alerts don't arrive

Open **Settings → Alert status**. It shows what is booked and when the last refresh
ran, and has buttons to send a test alert. Then check **Settings → Reliability**:

- Notifications must be allowed.
- Exact alarms must be allowed (only asked on Android 12/12L; newer versions grant it
  automatically).
- Battery: allow the app to run unrestricted. Xiaomi, Oppo, Vivo, Samsung and others
  need extra steps; see [dontkillmyapp.com](https://dontkillmyapp.com).
- Force-stopping the app cancels its alarms. Opening it again books them again.

## Building

Requires the Flutter SDK (stable channel) and JDK 17. On Windows, turn on Developer
Mode (needed for plugin symlinks).

```sh
flutter pub get
flutter test
flutter build apk --release
```

### Release signing

Phones only install an update if it is signed with the same key as the installed
version. Create the key once and keep it, and its passwords, safe and out of the
repository:

```sh
keytool -genkeypair -v -keystore ibadah-release.jks -keyalg RSA -keysize 4096 -validity 10000 -alias ibadah
```

Then create `android/key.properties` (ignored by git):

```properties
storeFile=C:/path/to/ibadah-release.jks
storePassword=...
keyAlias=ibadah
keyPassword=...
```

Without this file, release builds are signed with the local debug key and the build
prints a warning. Switching from a debug-signed release to a release-key build means
users have to uninstall once and reinstall.

## Code layout

- `lib/core/`: pure Dart. Prayer calculation, alert planner, settings model, Qibla.
  Covered by `test/`.
- `lib/services/`: plugins and I/O. Scheduling, location, permissions, hadith, widget.
  `refresh_service.dart` is the single entry point that recalculates and rebooks.
- `lib/state/`: Riverpod providers.
- `lib/ui/`: screens and shared widgets.
- `android/app/src/main/kotlin/com/toru/ibadah/PrayerWidgetProvider.kt`: the
  home-screen widget.
- `docs/design-notes.md`: decisions behind version 3.

## Credits

- Hadith text: [fawazahmed0/hadith-api](https://github.com/fawazahmed0/hadith-api),
  released under the Unlicense.
- Prayer calculation: [adhan_dart](https://pub.dev/packages/adhan_dart).
- Font: Reem Kufi.
