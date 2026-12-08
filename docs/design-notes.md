# Ibadah v2: Reliable Prayer Alerts and App Refresh

* **Author:** muhtadeetaron
* **Date:** 2026-12-07

## Overview

Ibadah v2 is a Flutter prayer-times app for Android. The author and their family use it, and it ships as open-source APKs on GitHub Releases (not the Play Store). Today the app shows the wrong prayer times and its alerts do not fire reliably.

This work fixes that first. Each day's prayer times are calculated in the phone's own timezone, with the current MWL method and Shafi madhab kept as they are. The next stretch of alerts is booked ahead as one-time exact alarms, so they fire without the app being opened and are still there after a reboot or an app update.

After alerts have been working for a few weeks, the app gets:
- an onboarding flow for permissions and location;
- new settings: per-prayer toggles, a reminder before each prayer, and automatic or manual location;
- a home-screen widget showing the next prayer;
- an offline hadith collection;
- a working Qibla screen;
- a visual redesign that borrows Apple's layout and motion while keeping the current colour seeds and the Reem Kufi font.

## Analysis

### Why alerts are wrong or missing today (confirmed in code)

- **Times are never recalculated.** `loadPrayerTimes` returns the cached `SalahTimes` whenever a cache exists and never checks its date (`lib/models/salah_times_provider.dart:95-100`). Alerts are only scheduled on first launch (`:171`).
- **Alerts drift.** Alerts repeat daily at a fixed clock time (`DateTimeComponents.time`, `lib/services/notification_service.dart:134`), so they drift further from the real prayer time every week.
- **The timezone is hard-coded to `Asia/Dhaka`.** This is in `notification_service.dart:28` and `salah_times_provider.dart:116,142-161`. The home countdown compares Dhaka-formatted times with the phone's own clock (`home_screen.dart:41,124`), so it is wrong outside Bangladesh.
- **Exact-alarm permission is never checked.** The app asks for exact alarms but never checks whether it has that permission. On Android 12–14 the alarm may be refused or delayed without any warning.
- **Notifications are set up more than once, concurrently.** `NotificationService.init()` runs in `main.dart:10` and again, without being awaited, in the provider constructor (`salah_times_provider.dart:78,87`).
- **Alert IDs come from `String.hashCode`.** That is not a stable identifier, so the app cannot reliably cancel one specific alert.
- **Sunrise and Qiyam get "Time for X" alerts.** Sunrise is not a prayer, and the Qiyam time crosses midnight.
- **Times are stored as text.** They are saved as locale-formatted `"h:mm a"` strings and parsed back in three places. This loses seconds and depends on the phone's language settings.
- **A failed city lookup blocks everything.** If the city-name lookup fails (`placemarkFromCoordinates`), the prayer times fail with it. A first launch with no internet shows nothing.
- **The GPS request can hang.** `getCurrentPosition` uses high accuracy and has no time limit.
- **High latitudes can crash the app.** Fajr and Isha are force-unwrapped. Under MWL those times can be missing in summer at high latitudes.
- **The notification permission request has a dead end.** It runs before the app UI starts, and a user who denied it for good is never sent to Settings.
- **The hadith card refetches constantly.** It creates a new network request every time the screen rebuilds, which is once per second (`hadith_card.dart:10`).
- **Qibla is computed but never shown.** There is no compass package, so this is new work, not a rework.
- **Release builds are signed with the debug key**, and the app ID is still `com.example.ibadah_v2` (`android/app/build.gradle:24,37`).
- **The only test is broken.** It is the stock counter test and fails.

### Main risks

1. **Signing and app ID must be settled before the first new release.**
   - If each build is signed with a per-machine debug key, a new APK may fail to install over the old one.
   - If the app ID changes later, the phone gets a second app, and the old app's repeating alarms keep firing next to the new ones.
2. **Old repeating alarms survive the upgrade.** *This is resolved by the `com.toru.ibadah` decision: the old app is uninstalled instead of upgraded (see Key Decisions). The details below apply only if the app ID were kept.*
   - The old v2 alarms repeat daily and use hashCode IDs, so they cannot be cancelled one by one.
   - The notification plugin re-arms them after an app update even if the app is never opened.
   - A one-time migration has to:
     - run `cancelAll()`;
     - delete the old notification channels;
     - delete the old stored data.
3. **The current code cannot run in the background.**
   - One Riverpod class asks for permissions, reads GPS, looks up the city name, calculates times, formats strings and schedules alerts.
   - A background job or boot handler has no UI and no providers, so that code would fail there without any message.
   - The calculation and scheduling must move into plain Dart functions that need no UI.
4. **Phone makers' battery savers (Xiaomi, Oppo, Vivo, Samsung).**
   - No code fully prevents these from killing scheduled work, and they kill background jobs at least as readily as alarms.
   - Force-stopping the app also clears all its alarms.
   - The real protection is booking many days ahead, asking for the battery exemption, and showing the alert status in the app.
5. **Timezone and daylight saving.**
   - Dart cannot read the phone's timezone name, so the app needs `flutter_timezone`, and it must be set up again in background code.
   - `adhan_dart` returns exact moments in UTC. The app should schedule those moments directly, and use the timezone only to display times and to decide where a day starts and ends.
   - Bangladesh has no daylight saving, so tests must cover a timezone that does.
6. **Two parts of the app may schedule at the same time.**
   - Opening the app and the background refresh can both reschedule alerts at once.
   - Alert IDs must be built from the date and the prayer, so rescheduling the same alert replaces it instead of making a copy.
   - Only alerts outside the current window should be cancelled.
7. **Failures are invisible.**
   - Logs go to logcat, which family members cannot see.
   - Without a status line in the app, an alert that silently stops working looks the same as one that works.

## Goals vs. Non-Goals

* **In-Scope Goals:**
  * **Release 1 (reliability):**
    * One release signing key, kept outside the repo, and the app ID `com.toru.ibadah`.
    * Release notes telling users to uninstall the old `com.example.ibadah_v2` app. That removes its alarms, so no in-app migration is needed.
    * Prayer times calculated each day in the phone's timezone and stored as typed date-times, not text.
    * One-time exact alarms with IDs built from the date and the prayer, booked 14 days or more ahead (see Key Decisions).
    * Recalculate on every app open. Alerts survive a reboot and an app update.
    * Sunrise and Qiyam: a decision on whether to alert and how to word it.
    * A high-latitude rule for MWL.
    * A city-lookup failure no longer blocks the prayer times.
    * A time limit on the GPS request.
    * Battery-exemption prompt with a link to dontkillmyapp.com for the phone's maker.
    * A status line, for example "Alerts on until 21 Dec · Dhaka, updated today".
    * A diagnostics screen and a test alert with its own ID range.
    * Unit tests for the scheduling logic covering:
      * Dhaka;
      * London across a daylight-saving change;
      * Oslo in June;
      * the midnight rollover;
      * reminder offsets;
      * ID uniqueness.
    * **Success target:** every alert fires within ±1 minute of the calculated time on the family's phones for 14 days, with the phone idle and the app unopened.
  * **Later releases:**
    * Settings: per-prayer toggles, a reminder offset, automatic or manual location.
    * An onboarding flow with plain-language permission steps, a "skip for now" option, and a re-check when the user returns.
    * An offline hadith collection.
    * A home-screen widget.
    * Qibla.
    * The visual redesign.
* **Out-of-Scope Non-Goals:**
  * Adhan audio.
  * iOS.
  * Play Store compliance.
  * Background location (`ACCESS_BACKGROUND_LOCATION`).
  * Changing the MWL + Shafi calculation.
  * Keeping v2's cached data.
  * Supporting downgrades.
  * Analytics or remote config.
  * Full hadith collections.
  * Hijri dates, Ramadan features and custom notification sounds.

## Alternatives Weighed

- **Rewrite the app in Kotlin and Compose.** Rejected by author. The bugs are in the app's own logic, not in Flutter, and a native app would face the same Android limits. The home-screen widget can be built with Flutter through `home_widget` and a small native layout.
- **Background location so the app can recalculate when the phone moves.** Rejected by author. It needs an "allow all the time" location prompt, uses more battery, and adds code to maintain. The app uses the last known location and recalculates whenever it is opened instead.
- **Default to the Karachi method with the Hanafi madhab** (common in Bangladesh). Rejected by author: MWL + Shafi stays.
- **Keep calling the Vercel hadith API.** Rejected: it is a free third-party site that can disappear. A bundled JSON collection is used instead.
- **A daily background job (workmanager) in Release 1.** Proposed for later. Reviewers found that booking 14–30 days ahead protects the alerts better, because battery savers kill background jobs as often as alarms. Add the job in a later release only if real use shows the booked days running out.
- **Re-arm from a final silent alarm instead of workmanager.** It has fewer moving parts on phones with aggressive battery savers. But it needs a native receiver and may need the calculation logic copied into Kotlin. Kept as a fallback option.
- **A full guided screen for the exact-alarm permission.** Mostly unnecessary.
  - Outside the Play Store, `USE_EXACT_ALARM` is granted automatically on Android 13 and later.
  - Declaring `SCHEDULE_EXACT_ALARM` with `maxSdkVersion="32"` means only Android 12/12L users need a prompt.
  - On those versions, if the permission is missing, the app falls back to less exact alarms and shows a warning.
- **Jetpack Glance for the widget.** Plain RemoteViews through `home_widget` is simpler and needs no Compose. The widget would read the next ~10 prayer times, stored as timestamps, and pick the next one itself.
- **Update the city whenever the phone moves more than 25 km.** Recalculating the times is cheap, so they are always recalculated. The 25 km check is kept only to avoid a needless network call to look up the city name.

## Key Decisions & Staging for Next Steps

**Decided:**
- Stay on Flutter.
- Android only.
- GitHub Releases APKs.
- MWL + Shafi.
- Keep the colour seeds and the Reem Kufi font, and use Apple-style layout and motion.
- Automatic location plus a manual city option.
- No adhan audio.
- **App ID becomes `com.toru.ibadah`** (decided 2026-12-07).
  - Android treats this as a different app from `com.example.ibadah_v2`, so the new APK installs next to the old one rather than over it.
  - The new app cannot cancel the old app's alarms.
  - The release notes must tell each family member to uninstall the old app. Uninstalling removes its alarms.
  - Because of this, the in-app `cancelAll()` migration of old v2 alarms is no longer needed. Release 1 only needs one release signing key, used for every APK from now on.
- **Staged delivery** (decided 2026-12-07). Release 1 contains only the alert fixes (S0–S2). Settings, onboarding, hadith, the widget, Qibla and the redesign come in later releases, once the alerts have worked on the family's phones for a few weeks.
- **No background job in Release 1** (decided 2026-12-07).
  - Release 1 books alerts 14–30 days ahead and recalculates on every app open.
  - Workmanager, or re-arming from a final silent alarm, is added only if real use shows the booked days running out.

**Still open (settle in `/egm-draft`):**
1. **How far ahead to book alerts (14 or 30 days).** 5 prayers × 2 alerts × 30 days = 300 alarms, under Android's limit of about 500 per app. Also decide what happens near the end of the window, such as a notification saying "Open Ibadah to keep alerts running".
2. **Sunrise and Qiyam.** No alert, reworded alerts such as "Fajr ends" and "Last third of the night begins", or an opt-in toggle.
3. **Which timezone in manual-city mode:** the phone's or the chosen city's.
4. **What the app does when:**
   - location is denied and no city is set;
   - the phone is offline on first launch;
   - the user travels without opening the app.
5. **The reminder offset.**
   - One value for all prayers, or one per prayer.
   - Which values to offer.
   - Whether the on-time alert still fires.
6. **What triggers recalculation besides app open and reboot.**
   - Time and timezone changes, and exact-alarm permission changes.
   - Is opening the app enough, or is a small Kotlin receiver needed?
7. **Hadith source.** Which collection and translation, and whether its licence allows an open-source repo. For example, Nawawi's 40, or about 365 entries.
8. **Apple-style visual rules.** 3–5 concrete rules or reference screens, plus what the Qibla screen must do.
9. **How the family learns about updates** and checks that an APK is genuine.

**Build order:**
1. A pure Dart calculation and alert planner.
2. A typed settings store that works without UI.
3. A location source (GPS or manual).
4. A thin scheduler that turns the plan into alarms and owns the notification channels.
5. A single `refresh(reason)` function that is safe to run more than once. App open, boot and migration all call it.
6. Permissions and onboarding, which report status but never schedule.
7. The UI, widget, Qibla, hadith and redesign, which only read from steps 1, 2 and 5.

**Stages:**
- **S0 Identity:** release keystore and the `com.toru.ibadah` app ID. This means updating the `applicationId` and `namespace` in `android/app/build.gradle` and the Kotlin `MainActivity` package path. Release notes tell users to uninstall the old app.
- **S1 Core:** calculation, planner, tests and device timezone.
- **S2 Scheduling and migration.**
  - Ship this alone as the reliability release.
  - Check with `adb shell dumpsys alarm` (only new IDs, no repeating alarms).
  - Force Doze with `dumpsys deviceidle force-idle` and confirm a test alert still fires.
  - Confirm alarms are correct after `adb reboot` and after a manual timezone change.
- **S3 Background refresh** (only if needed).
- **S4 Settings and onboarding.**
- **S5 Offline hadith.**
- **S6 Widget.**
- **S7 Qibla and redesign.**
