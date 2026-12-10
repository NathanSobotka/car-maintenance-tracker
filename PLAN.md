# CarVitals build plan

This plan builds the app in phases. Each phase ends with something you can install on your phone and try. Do the phases in order. Later phases depend on earlier ones.

Read these first: README.md (setup), DESIGN.md (how it looks and what it does), CLAUDE.md (rules for working in this repo).

## Status

Phases 0, 1, 2 and 3 are done. Phase 0: the project is scaffolded as CarVitals (package `car_vitals`, app id `com.nathansobotka.car_vitals`), the Drift code generates and the debug build installed on the Samsung (SM S948U, Android 17). The launcher icon comes from `flutter_launcher_icons.yaml`. Phases 4, 5, 5b, 6 and 7 are done (checked on the phone). Phase 9 is done: the app is signed with its own release key and was reinstalled from a backup on 2026-12-10. Phase 8 is done (widgets checked on the phone); its photo extras are not built (below).

## Which model for which job

These are suggestions based on how hard each job is, not benchmarks. Switch up if a model keeps getting something wrong, and switch down for repetitive work to save time and cost.

| Model | Good for | Examples in this app |
|---|---|---|
| Opus 5.5 | Hard, risky or hard to test work where a subtle bug is costly | Bluetooth trip tracking (Kotlin foreground service and GPS), the mileage calibration math, database migrations, the Android widget bridge, backup and restore |
| Sonnet 5.5 | The default for most building | Screens that match the mockups, forms, Drift queries, reminders and notifications, animations, receipt photos, recalls and specs lookups, fixing compile errors |
| Haiku 5.5 | Small, repetitive, low risk jobs | Adding catalog rows, copy and label text, README edits, renaming, boilerplate tests, formatting |

Rules of thumb:
- If a bug would silently corrupt data or drain the battery, use Opus.
- If it is mostly layout and wiring, use Sonnet.
- If you could do it with find and replace, use Haiku.
- Test any Opus phase on your real phone before you rely on it.

## Phases

### Phase 0: Make it compile and run (small)

Goal: the project builds and shows something on your phone.

- Run `flutter create . --project-name car_vitals` and add packages (README Step 3), and set the app label to CarVitals, register the catalog asset, run `dart run build_runner build`.
- Fix any compile errors in the Drift code.
- A `main.dart` that opens the database, seeds the catalog and shows a plain list of makes.
- Done when: the app installs on your phone and the makes list shows 27 brands.
- Model: Sonnet. Needs your computer, since cloud sessions here cannot run Flutter.

### Phase 1: Theme, navigation and the two mockup screens

Goal: the app looks like the mockups, using sample data.

Status: built and checked against the mockup PNGs in a 390 by 844 render (borders, dividers and the bottom bar on the same pixel, text within 1 pixel). On the phone the screens look right by eye. The 50 percent overlay against the mockup PNGs has not been done. Buttons for later phases say "not built yet" when tapped.

- AppTheme with the color, text and spacing tokens from DESIGN.md. Bundle the Inter font.
- Bottom navigation, Home screen and Vehicle detail screen, built to the exact numbers in DESIGN.md.
- Add `lib/ui/motion.dart` with the motion tokens, and the basic press feedback.
- Done when: a screenshot of the phone matches the mockup PNGs in docs/mockups/ when laid over each other at 50 percent opacity.
- Model: Sonnet.

### Phase 2: Vehicles for real

Goal: add, edit and delete your own cars.

- Add vehicle form with make, model and trim dropdowns from the catalog, with typed entry as a fallback.
- Drivetrain, paint color and VIN fields. Add the Drift migration for any new columns.
- Home and detail screens read from the database instead of sample data.
- "Sold or no longer own" (keeps history, ends reminders, can be restored) and "Delete permanently" actions, plus the Sold cars list. See DESIGN.md, Cars you no longer own.
- Per car tracking mode, manual by default, so a car with no Bluetooth works from the start.
- Done when: you add your real car and it shows on Home after restarting the app.

Status: built. `flutter analyze` is clean and 13 tests pass (add from the catalog, typed car, validation, sold and restore, delete, the empty states, and the schema 1 to 2 upgrade). Checked on the phone: a real car was added and was still there after restarting the app. Details: Drift schemaVersion is now 2 (drivetrain and paint color added, with a migration). Home, Vehicle detail and the Sold cars list read from the database through `GarageStore`. `lib/sample/` is gone. The three dot menu on Vehicle detail has Edit car, Sold or no longer own (or Restore), and Delete permanently. Delete uses a confirm dialog for now. Slide to confirm and Export history first arrive in Phases 5 and 9. Status chips and "Coming up" use simple thresholds (1000 mi or 30 days) until Phase 4 replaces them with the editable intervals.
- Model: Sonnet. Haiku for catalog additions (for example, adding drivetrain choices to data/catalog.txt).

### Phase 3: Service records, mileage and receipts

Goal: log what you did to the car.

- Add service record form and the one tap quick log buttons.
- MileageReadings table. Every typed mileage becomes a reading.
- Receipt photos: camera or gallery, resize, save in the app folder, thumbnails, full screen view.
- Done when: you log an oil change with a receipt photo and see it in the history.
- Model: Sonnet.

Status: done. Checked on the phone: an oil change with a receipt photo was logged and showed in the history. `flutter analyze` is clean and 20 tests pass, including the schema 2 to 3 upgrade. Drift schemaVersion is 3: new MileageReadings and ReceiptPhotos tables, and the single photoPath column on ServiceRecords is gone (any old photo moves into ReceiptPhotos, and each car's typed mileage becomes its first reading). Built: Update mileage sheet (Home hero button and the Miles tile on Vehicle detail), Add service form, quick log buttons with Undo, receipt photos from camera or gallery (resized to 1,600 px by the picker, saved in the app folder, thumbnails, full screen pinch to zoom viewer, delete), a service record screen, and file cleanup when a record or car is deleted. Left for later: editing a saved record, and Photos in backup (Phase 9).

### Phase 4: Reminders and the fail safe mileage estimate

Goal: dependable reminders that work with no Bluetooth tracking at all. Manual mode (see DESIGN.md, Manual mileage mode) is built here and stays as the fallback for every car.

- Editable maintenance intervals per vehicle (miles, months, or both, whichever comes first).
- Daily average miles and the estimated due date.
- Local notifications scheduled and rescheduled on every update. The monthly "update your mileage" nudge.
- Samsung battery setup instructions inside the app.
- Done when: a test reminder set for one day ahead fires on your phone with the screen off.
- Model: Sonnet for the screens and notifications. Opus for the estimate and rescheduling logic, with unit tests.

Status: done. Checked on the phone: the test reminder arrived on Dec 10 at 9:00. `flutter analyze` is clean and 63 tests pass: 38 on the reminder engine, plus the schema 3 to 4 upgrade and the new screens. Drift schemaVersion is 4: new MaintenanceIntervals (per car, seeded with a starting schedule labeled "check your owner's manual") and AppSettings tables. Built: a pure Dart reminder engine in `lib/logic/reminder_engine.dart` (daily average from typed readings, estimated due dates, whichever comes first, due soon at 500 mi or 30 days, overdue only from firm facts), notifications rescheduled after every change (a firm date gets a notice 7 days before and on the day at 9:00, an estimate gets one 10 days before; monthly mileage nudge 30 days after the last reading), the Reminders tab, interval editing with a preview and Reset to default, your own services on the schedule, one time reminders with Mark done, a Settings tab with the nudge switch and a test notification, and the Samsung battery setup screen. Notifications use inexact alarms, so Android may deliver one a few minutes late.

### Phase 5: Animation and performance pass

Goal: smooth and fast, as in the Animation and performance section of DESIGN.md.

- Ring and number animations, staggered card enter, hero transition, slide to confirm, skeletons.
- Profile mode run on your phone. Fix every red frame on Home, Vehicle detail and a 500 record history list.
- Reduced motion support.
- Done when: DevTools shows no red frames on those screens on your phone.
- Model: Sonnet. Opus only if a stubborn frame drop remains.

Status: done, with one known exception below. `flutter analyze` is clean and 73 tests pass. Built: staggered card enter on Home, the Reminders tab and the history list (first load only, 40 ms apart, 8 at most); number count up on the Vehicle detail stat tiles; a loading skeleton that shows only if the database takes over 150 ms; status chip cross fade; slide to confirm for permanently deleting a car (thumb past 85 percent, spring back, light haptic, screen readers confirm with a double tap); a 5 second Undo for Mark done; and every animation reads its duration and curve from `lib/ui/motion.dart` and respects "Remove animations". Messages and Undo now float above the bottom bar instead of covering it. Not built because nothing on screen uses them yet: the ring and the hero transition (Home no longer has the big card or a car drawing). Measured on the Samsung (SM S948U, 120 Hz, profile mode) with `flutter run --profile -t tool/perf_main.dart`, which runs the app on a throwaway database (3 cars, one with 500 service records) and prints Flutter's own frame times to `adb logcat -s flutter`. Scrolling the 500 record history, two hard flings and the Reminders tab all stayed under the frame budget: build 0.3 ms and raster 1.2 ms at the median, and no frame over 2.7 ms in the flings. Exception: four frames out of about 460 were slow, each the first frame of a screen opening for the first time (raster 23 ms opening the car, 14 ms opening the Reminders tab). So "no red frames" is met while scrolling, not strictly on a screen's first open. Not measured: cold start time, and DevTools itself (it needs a browser), so the numbers come from the logged frame times instead. Re-run it after big UI changes.

### Phase 5b: Dark theme

Goal: the whole app has a dark look, chosen in Settings. Placed after Phase 5 so the screen set and animations are settled and every screen is themed once. (Named 5b so the later phase numbers do not change.)

- Dark color tokens in `AppTheme` next to the light ones, and `AppTheme.dark`. No hex values in widgets, so any widget that still holds one is fixed here.
- Settings option: Light, Dark or Follow phone (the default). Saved on the phone. Status bar and navigation bar icons switch with the theme.
- Make a mockup of Home and Vehicle detail in dark first, since the mockups are the source of truth. Start the palette from the widget dark colors in DESIGN.md (background #121214, border #2A2A2E, text #F4F4F5, muted text #A1A1AA) and check text contrast is at least 4.5 to 1.
- Status chips and progress bars need dark versions of the success, warning and danger colors.
- Done when: every built screen is checked on your phone in both themes, and switching themes does not need a restart.
- Model: Sonnet.

Status: done. Checked on the phone in both themes: Home, Vehicle detail, Reminders, a car's reminders, Settings, the Update mileage sheet and the Add service form in dark, and a live switch to Light with no restart. `flutter analyze` is clean and 83 tests pass, including the contrast of every text pair in both palettes. Built: dark mockups first (`docs/mockups/a_home_dark`, `a_vehicle_detail_dark`; the Home one still shows the old big card), `AppPalette` with the dark tokens next to the light ones, `AppTheme.dark`, an Appearance choice in Settings (Follow phone, Light, Dark), the saved theme read before the first frame so a dark theme never flashes light, the phone's own light/dark switch followed live, and status bar icons that follow the theme. Not checked on the phone: the date picker and the photo viewer in dark.

### Phase 6: Specs and recalls

Goal: pull up details when you add a car, and warn about recalls.

- VIN decode (NHTSA vPIC) and fuel economy (EPA fueleconomy.gov) filling the car specs card. Fields that cannot be looked up stay typed by hand and are marked as such.
- Recall check by VIN, with a notification and a badge.
- Done when: your real VIN fills in engine, transmission and drive, and the recall check runs.
- Model: Sonnet. Needs internet. Check each service's current terms and rate limits before relying on it.

Status: done, checked on the phone 2026-12-09 (Fill from VIN and Check now worked with the real VIN). Built and tested (131 tests pass). Findings from checking the services on 2026-12-09:
- NHTSA vPIC (VIN decode) needs no key. Its FAQ says there is no daily limit, its About page mentions quotas and automatic throttling, so the app asks only when you tap, when a car is added, or once a day per car.
- NHTSA recalls has no working VIN lookup (the VIN addresses answer 403). Recalls are found by make, model and year, so they say a recall exists for that kind of car, not that yours is still open. The Recalls screen links to NHTSA's own VIN page for the exact answer, and you mark each recall Fixed or Dismissed.
- EPA fueleconomy.gov needs no key and publishes no limits. It fills the three mpg numbers only, after you pick which version of the model is yours. The VIN decode fills engine, transmission and drive.
- Decided 2026-12-09: recalls stay by make, model and year. Status for your exact car by VIN was looked at and dropped, since no free source allows apps to ask. The "Check my VIN on NHTSA" button stays.
- Not built: the weekly check while the app is closed (it needs a background job plugin). Recalls are checked when the app opens or returns to the front, at most once a day per car.

### Phase 7: Bluetooth trip tracking, parking and calibration (hardest)

Goal: the main mileage method from DESIGN.md.

- Kotlin broadcast receiver for the car's Bluetooth connect and disconnect, and a foreground service that measures distance with GPS during the drive.
- Settings screen to choose the car's Bluetooth device and link it to a vehicle.
- Trips table, adding trip miles to the estimated mileage, and the calibration factor against typed odometer readings.
- Where did I park: save the position on disconnect, and show it on a map.
- Done when: a real drive of a few miles is recorded, and the estimate lands close to your odometer.
- Model: Opus. Write the design down in this file before building. Expect several test and fix rounds on a real phone, because this is where Android background limits and Samsung battery settings bite.

Status: done, checked in a real drive on 2026-12-09 (trip, parking spot, mileage estimate and the widget updating with the app closed). Design in DESIGN.md, "Phase 7 build design"; 162 Dart tests and 10 Kotlin distance tests pass. Known limits:
- Finished drives are saved into the app's database when the app opens or comes to the front, so the estimate and its notifications catch up then, not the moment the drive ends.
- The Google Maps key is read from `android/local.properties` (`MAPS_API_KEY=`), which git ignores. The Phase 9 release key's SHA-1 is added to the key's restrictions.

### Phase 8: Widgets and car photo cutout

Goal: the eight home screen widgets from DESIGN.md.

- Native Android widgets fed by the app (for example, with the home_widget package; check that it is still maintained).
- Car photo import from camera, gallery or a shared screenshot, on device cutout, crop and preview.
- Widgets shrink images to about 600 px wide so Android does not crash them.
- Widget appearance styles from DESIGN.md (Opaque, Translucent, Frosted, Liquid glass, Clear): a style picker with live preview, opacity, tint, radius and text color, drawn as cached bitmaps. Make a mockup of each style first. Frosted from the wallpaper depends on what current Android allows, so start with the car photo backdrop.
- Done when: all eight widgets can be added to your home screen and update when data changes.
- Model: Opus for the native bridge. Sonnet for the Flutter side and the photo flow.

Status (2026-12-09):
- Done: widget style mockup (`docs/mockups/widgets_styles.png`). Car photo flow, checked on the phone. The user replaced the original eight widgets with the 17 in `docs/WIDGETS.md`: all are drawn in Flutter in the five styles with a palette color option, light and dark, with empty states.
- Done, checked on the phone (2026-12-09): the Android widget bridge (`HomeWidgets.kt`). Four providers, one per size (4x2, 4x1, 2x2, 2x3), so the Android picker lists four entries; placing one opens the app's editor to pick which design of that size, the car and the look. Each placed widget's settings are saved under `widget:<id>` in the settings table and can be changed at any time from Settings, Your widgets, or the widget's own Settings on a long press. "Add to home screen" in the editor asks the launcher to place one. Flutter draws each widget off screen to a PNG (2.75x) and Android shows it; taps open the matching screen, Quick actions has four tap areas.
- Widgets redraw when the app's data changes (a typed mileage, a logged service), when the app comes back to the front, and after every drive even with the app closed: when a trip ends, `BackgroundRefresh.kt` starts the app's Dart code without a screen (`backgroundMain`, `lib/background.dart`) to save the trip, redraw the widgets and reschedule reminders. Built, waiting for the phone check after a real drive.
- Limits: a day that passes while the app is closed shows on the widget the next time the app opens or a drive ends. Parked map shows a picture of the real Google map around the spot (built 2026-12-10, checked on the phone with the app open; a redraw after a drive with the app closed is not checked yet). Without a Maps key or when the map does not load it draws the placeholder.
- Not done: the Share menu import, the brush to fix cutout edges, the license plate blur.

### Glovebox (added 2026-12-10)

The History tab is now the Glovebox (DESIGN.md, screen 6). Schema 8 adds `glovebox_items`. Status: done, checked on the phone 2026-12-10 (unlock, take a photo, upload one, locks again). Photos only: PDF files cannot be added.

### Phase 9: Backup, export and release

Goal: your data is safe and the app is easy to update.

- Backup file export and restore, saved to Google Drive.
- CSV export and a service history PDF.
- Your own signing key (kept outside the repo), version bump process, release build tested with `adb install -r`.
- Done when: you back up, uninstall, reinstall and restore with everything intact.
- Status (2026-12-09): backup and restore done, checked on the phone 2026-12-09 (back up to Drive, then restore). Settings → Backup: "Back up now" saves one zip (database, receipt and car photos, settings) through Android's save screen, where Google Drive can be picked. "Restore from backup" checks the file before changing anything (manifest, that the database opens and upgrades, the car count), shows what is in it, asks with slide to confirm, then replaces the data in one transaction and swaps the photo folders. Photo paths are pointed at the new install. Widget placements and a drive in progress are not in the backup. CSV and PDF export built and checked on the phone 2026-12-10: Settings → Export (all cars or one, sold cars included), and "Export history first" in the delete dialog, both through the share sheet. Not built Signing key and release build done 2026-12-10: the key is outside the repo, `android/key.properties` (ignored) points at it, version 1.0.0+2. Checked on the phone: back up, uninstall, install the signed release, restore, everything as before. Its SHA-1 is on the Maps key. Automatic Drive backups stay for later.
- Model: Opus for backup and restore. Sonnet for the exports. Haiku for the release notes.

## Every phase

- Run the app on your phone before calling a phase done.
- If tables change, bump the Drift schemaVersion and write a migration. Make a backup first once Phase 9 exists.
- Update README.md and DESIGN.md if something changed. Do not change INSTALL.md unless you ask.
- Commit and push at the end of each phase.
