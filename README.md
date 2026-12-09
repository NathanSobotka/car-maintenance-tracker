# Car Maintenance Tracker

An Android app (built and tested on a Samsung phone) that tracks service history for your vehicles and reminds you when something is due, like an oil change or tire rotation. Data lives on the phone, so it works offline in the garage.

## Tech stack

| Part | Choice | Why |
| --- | --- | --- |
| App framework | Flutter (Dart) | Works great in VS Code, one codebase, easy to add iPhone later |
| Local database | Drift (SQLite) | Typed queries, easy to learn, no server needed |
| State management | Riverpod | Simple way to share data between screens |
| Reminders | flutter_local_notifications | Schedules notifications on the phone |
| Photos | image_picker | Take or pick a receipt photo |
| Backend | None to start | Add Firebase or Supabase later if you want login and sync |

If you would rather build in Kotlin with Jetpack Compose, use Android Studio instead of VS Code. It is the better editor for that route.

## Data model

The tables are written in Drift in `lib/data/tables.dart`.

**Your data**

| Table | Main columns |
| --- | --- |
| Vehicles | nickname, year, makeId, modelId, trimId (from the catalog), customMake, customModel, customTrim (for cars not in the catalog), vin, currentMileage |
| ServiceRecords | vehicleId, type, serviceDate, mileage, cost, notes, photoPath |
| Reminders | vehicleId, serviceType, dueDate, dueMileage, repeatMonths, repeatMiles, completed, notificationId |

A reminder must have a due date, a due mileage, or both. Deleting a vehicle deletes its service records and reminders.

**Vehicle catalog** (read only, filled on first launch)

| Table | Main columns |
| --- | --- |
| CarMakes | name |
| CarModels | makeId, name, yearStart, yearEnd |
| CarTrims | modelId, name |

## Vehicle catalog

The catalog covers 27 brands, around 230 models and around 1,000 trims: Toyota, Nissan, Mazda, Honda, Ford, Chevrolet, Kia, Hyundai, Dodge, Jeep, Ram, Chrysler, GMC, Subaru, Volkswagen, BMW, Mercedes-Benz, Audi, Lexus, Tesla, Acura, Infiniti, Genesis, Buick, Cadillac, Mitsubishi and Volvo.

It was written from general knowledge, not pulled from an official source. Models and years are solid, but trims change from year to year, so treat the trims as a starting list. That is why Vehicles has custom make, model and trim columns, so a car that is missing never blocks someone.

To add or fix cars:
1. Edit `data/catalog.txt` (one model per line, the format is explained at the top of the file).
2. Run `python3 tools/build_catalog.py`. This rebuilds `assets/vehicle_catalog.json` and checks for typos and duplicates.
3. The app loads that JSON the first time it creates its database. To see changes on a phone that already ran the app, uninstall the app and run it again, or bump schemaVersion and add a migration that calls seedCatalog (it skips rows that already exist).

For an official list of makes and models by year, the free NHTSA vPIC API (https://vpic.nhtsa.dot.gov/api) is the place to look. It is good for makes and models but weak on trims.

## What to install

### On your computer

1. **VS Code**: https://code.visualstudio.com
2. **Flutter SDK**: https://docs.flutter.dev/get-started/install (pick your OS, then Android)
3. **Android SDK**: easiest way is to install Android Studio once and let it download the SDK and command line tools. You do not have to use it as your editor afterward.
4. **Java JDK**: Android Studio bundles one, so you normally do not need a separate install.
5. **Samsung USB driver** (Windows only): https://developer.samsung.com/android-usb-driver

Check everything with:

```
flutter doctor
```

Fix anything it marks with a red X. Accept the Android licenses when asked:

```
flutter doctor --android-licenses
```

### VS Code extensions

- **Flutter** (also installs Dart)
- **Dart**
- **Error Lens** (optional, shows errors inline)
- **Pubspec Assist** (optional, makes adding packages easier)

## Set up this project

This repo has the database code and the catalog, but not the Flutter Android scaffolding yet. Create it inside the repo folder:

```
cd car-maintenance-tracker
flutter create . --org com.yourname --platforms android --project-name car_tracker
code .
```

Then add the packages in the next section. Open `pubspec.yaml` and register the catalog file under the flutter section:

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/vehicle_catalog.json
```

Finally generate the Drift code (needed before the app compiles, because database.g.dart is not committed):

```
dart run build_runner build
```

## Packages to add

Run these inside the project folder:

```
flutter pub add flutter_riverpod
flutter pub add drift drift_flutter path_provider
flutter pub add flutter_local_notifications timezone flutter_timezone
flutter pub add permission_handler
flutter pub add image_picker
flutter pub add intl
flutter pub add share_plus csv
flutter pub add --dev drift_dev build_runner
```

What each one does:

- **flutter_riverpod**: state management
- **drift, drift_flutter, path_provider**: the local database and where it is stored
- **flutter_local_notifications, timezone, flutter_timezone**: scheduling reminders at the right local time
- **permission_handler**: asks for notification permission
- **image_picker**: receipt photos
- **intl**: date and currency formatting
- **share_plus, csv**: export service history
- **drift_dev, build_runner**: generate the database code

After you write your Drift tables, generate the code with:

```
dart run build_runner build
```

Use `dart run build_runner watch` to regenerate automatically while you work.

## Run the app on your Samsung phone

### One time phone setup

1. Open **Settings > About phone > Software information**.
2. Tap **Build number** 7 times to turn on Developer options.
3. Go to **Settings > Developer options** and turn on **USB debugging**.

### Run it

1. Plug the phone into your computer with a USB cable.
2. Tap **Allow** on the "Allow USB debugging?" prompt on the phone.
3. Check the phone shows up:
   ```
   flutter devices
   ```
4. Run the app:
   ```
   flutter run
   ```
   Or press F5 in VS Code and pick your phone in the bottom right device selector.

While it runs, press `r` in the terminal for hot reload (instant UI updates) and `R` for a full restart.

### Wireless option

Developer options has **Wireless debugging**. Turn it on, tap **Pair device with pairing code**, then:

```
adb pair <ip>:<pairing port>
adb connect <ip>:<port>
```

### Install it for real use (no cable)

Build an APK and install it:

```
flutter build apk --release
```

The file ends up at `build/app/outputs/flutter-apk/app-release.apk`. Install it with the phone plugged in:

```
adb install build/app/outputs/flutter-apk/app-release.apk
```

Or copy the APK to the phone and open it. Samsung will ask you to allow installs from that app (My Files or your browser). Say yes once.

## Set up reminders

Reminders come in two flavors, and they work differently.

**Date based** (for example "oil change on June 1"): schedule a notification for that date. This is the easy one.

**Mileage based** (for example "oil change at 75,000 miles"): the phone does not know your mileage, so it cannot fire a notification on its own. The usual approach is:
1. Whenever the user updates the current mileage, check every reminder for that vehicle.
2. If the new mileage is at or past the due mileage (or within a margin, like 500 miles), show a notification right away.
3. Optionally pair it with a date as a backup, like "or in 6 months, whichever comes first."

### Steps

1. **Android permissions.** Add these to `android/app/src/main/AndroidManifest.xml` inside the manifest tag:
   ```xml
   <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
   <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
   <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
   ```
   Also follow the setup in the flutter_local_notifications readme for the boot receiver and scheduled notification receivers. It changes between versions, so read the current one.
2. **Ask for permission at runtime.** Android 13 and newer needs the user to approve notifications. Use permission_handler to ask when the user first adds a reminder, not at app launch.
3. **Initialize the plugin** in `main()`, set up the timezone data, and create a notification channel (for example "Maintenance reminders").
4. **Schedule** with `zonedSchedule`, using the reminder's id as the notification id so you can cancel or update it later.
5. **Cancel** the notification when a reminder is completed or deleted.
6. **Reschedule after reboot.** Phones forget scheduled notifications on restart unless the boot receiver is set up. Test this.

### Samsung gotcha

Samsung's battery saver can stop notifications from arriving on time. If reminders show up late or never during testing:
- **Settings > Apps > your app > Battery > Unrestricted**
- **Settings > Battery > Background usage limits**, and make sure the app is not in "Sleeping apps" or "Deep sleeping apps"

It is worth adding a small in app tip that tells users to do this.

## Suggested build order

1. Done: Drift tables, catalog and seeding are written. Run build_runner to generate the code.
2. Vehicle list screen with an "add vehicle" form.
3. Vehicle detail screen showing its service history.
4. "Add service record" form, which also updates the vehicle's mileage.
5. Reminders: date based first, then mileage based.
6. Receipt photos.
7. CSV export.
8. Optional: VIN lookup using the free NHTSA vPIC API (https://vpic.nhtsa.dot.gov/api), so users do not type make, model and year.
9. Optional: add Firebase or Supabase for login and cloud backup.

## Folder layout idea

```
assets/        vehicle_catalog.json (made by tools/build_catalog.py)
data/          catalog.txt (the catalog source you edit)
tools/         build_catalog.py
lib/
  main.dart
  data/        tables.dart, database.dart, catalog_seeder.dart
  features/
    vehicles/
    service_records/
    reminders/
  services/    notification setup, export
```

## Handy commands

| Command | What it does |
| --- | --- |
| flutter doctor | Checks your setup |
| flutter devices | Lists connected phones and emulators |
| flutter run | Runs the app on a device |
| flutter pub get | Installs packages after editing pubspec.yaml |
| dart run build_runner build | Generates Drift code |
| flutter build apk --release | Builds an installable APK |
| flutter clean | Clears build files when things act weird |

## Troubleshooting

- **Phone not showing in flutter devices:** try another cable (some are charge only), re-accept the USB debugging prompt, or revoke USB debugging authorizations in Developer options and plug in again.
- **Gradle or build errors after a Flutter upgrade:** run `flutter clean`, then `flutter pub get`, then try again.
- **Reminders not firing:** check notification permission, exact alarm permission, and the Samsung battery settings above.
