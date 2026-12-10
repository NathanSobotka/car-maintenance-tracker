# CarVitals

CarVitals is the app's name. The GitHub repo is still called car-maintenance-tracker.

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
| Vehicles | nickname, year, makeId, modelId, trimId (from the catalog), customMake, customModel, customTrim (for cars not in the catalog), vin, currentMileage, trackingMode (manual or bluetooth), soldDate, soldMileage, soldPrice (set when you no longer own the car) |
| ServiceRecords | vehicleId, type, serviceDate, mileage, cost, notes, photoPath |
| Reminders | vehicleId, serviceType, dueDate, dueMileage, repeatMonths, repeatMiles, completed, notificationId |
| VehicleSpecs | vehicleId, specKey (engineSize, oilType, tireSize and so on), value, source (vin, epa or user), verified |
| Recalls | vehicleId, campaignNumber, component, summary, consequence, remedy, reportDate, status (new, seen, fixed or dismissed) |
| Trips | vehicleId, eventId (unique), startedAt, endedAt, rawMiles (GPS, before calibration), isTest |
| ParkedLocations | vehicleId, eventId (unique), latitude, longitude, accuracyMeters, parkedAt (newest 10 per car) |

Vehicles also has bluetoothName, bluetoothAddress, gpsCalibration and gpsCalibrationLearnedAt (schema 6), and photoOriginalPath, photoCutoutPath and photoWidgetPath (schema 7).

The car cutout uses Google ML Kit subject segmentation on the phone. It needs no API key. The model downloads once through Google Play services, so the first cutout needs internet.

**Google Maps key (parking map):** add `MAPS_API_KEY=your-key` to `android/local.properties`. That file is not committed. Without a key the parking screen shows an Open in Maps button instead of the map.

A reminder must have a due date, a due mileage, or both. Deleting a vehicle deletes its service records and reminders.

**Vehicle catalog** (read only, filled on first launch)

| Table | Main columns |
| --- | --- |
| CarMakes | name |
| CarModels | makeId, name, yearStart, yearEnd |
| CarTrims | modelId, name |

## Vehicle catalog

The catalog covers 27 brands, around 230 models and around 1,000 trims: Toyota, Nissan, Mazda, Honda, Ford, Chevrolet, Kia, Hyundai, Dodge, Jeep, Ram, Chrysler, GMC, Subaru, Volkswagen, BMW, Mercedes-Benz, Audi, Lexus, Tesla, Acura, Infiniti, Genesis, Buick, Cadillac, Mitsubishi and Volvo.

It only lists model years 2000 and newer. It was written from general knowledge, not pulled from an official source. Models and years are solid, but trims change from year to year, so treat the trims as a starting list. That is why Vehicles has custom make, model and trim columns, so a car that is missing never blocks someone.

To add or fix cars:
1. Edit `data/catalog.txt` (one model per line, the format is explained at the top of the file).
2. Run `python3 tools/build_catalog.py`. This rebuilds `assets/vehicle_catalog.json` and checks for typos and duplicates.
3. The app loads that JSON the first time it creates its database. To see changes on a phone that already ran the app, uninstall the app and run it again, or bump schemaVersion and add a migration that calls seedCatalog (it skips rows that already exist).

For an official list of makes and models by year, the free NHTSA vPIC API (https://vpic.nhtsa.dot.gov/api) is the place to look. It is good for makes and models but weak on trims.

## Install it on your computer and phone

Everything in this section runs on your own computer, not in a cloud session. The same steps are also in INSTALL.md.

**The short version**

1. Clone the repo (Step 1).
2. Install VS Code, Flutter and Android Studio, then run `flutter doctor` until it is clean (Step 2).
3. In the repo folder run the setup commands (Step 3).
4. On the phone turn on Developer options, turn off Auto Blocker, turn on USB debugging (Step 4).
5. Plug in the phone, tap Allow, run `flutter run` (Step 5).
6. Run `flutter build apk --release` and `adb install` to keep the app without the cable (Step 6).

**What you will see:** until the screens in PLAN.md are built, the app only shows what the current phase added. Phase 0 is the first one that gives you something to install.

### Step 1: Get the code onto your computer

Pick one.

**Option A: GitHub**

The repo is private, so git will ask you to sign in to GitHub the first time (a browser window or a personal access token). Install Git first if you do not have it (https://git-scm.com/downloads).

```
git clone https://github.com/NathanSobotka/car-maintenance-tracker.git
cd car-maintenance-tracker
```

**Option B: zip file**

Unzip the folder somewhere easy, like your Documents folder, then open a terminal in it.

### Step 2: Install the tools (one time)

You need Git, VS Code, the Flutter SDK, and Android Studio (only for the Android SDK).

Official links are the safest route:
- Git: https://git-scm.com/downloads
- VS Code: https://code.visualstudio.com
- Flutter SDK: https://docs.flutter.dev/get-started/install (choose your OS, then Android)
- Android Studio: https://developer.android.com/studio

Optional shortcuts with a package manager (not tested here, so fall back to the links above if one fails):

```
# Windows (winget)
winget install Git.Git
winget install Microsoft.VisualStudioCode
winget install Google.AndroidStudio

# Mac (Homebrew)
brew install git
brew install --cask visual-studio-code android-studio flutter

# Linux (Ubuntu or similar)
sudo apt install git
sudo snap install flutter --classic
```

#### Android Studio setup

1. Open Android Studio once and finish the setup wizard so it downloads the Android SDK.
2. Open Settings (or Preferences on Mac) > Languages and Frameworks > Android SDK > SDK Tools tab.
3. Tick Android SDK Command line Tools (latest) and click Apply.
4. Windows only: install the Samsung USB driver from https://developer.samsung.com/android-usb-driver

#### VS Code extensions

Open VS Code, go to the Extensions panel, and install:
- Flutter (this also installs Dart)
- Error Lens (optional, shows errors inline)

#### Check everything

```
flutter doctor
flutter doctor --android-licenses
```

Press y to accept each license. Run `flutter doctor` again and fix anything with a red X before moving on. A missing Chrome or Visual Studio warning is fine, since this app only targets Android.

### Step 3: Finish the project setup (one time)

Run these inside the repo folder.

1. Create the Android files around the existing code:
   ```
   flutter create . --org com.yourname --platforms android --project-name car_vitals
   ```
   Then set the app icon: `flutter pub add --dev flutter_launcher_icons`, then `dart run flutter_launcher_icons` (settings are in `flutter_launcher_icons.yaml`). Then set the name shown under the icon on your phone. Open `android/app/src/main/AndroidManifest.xml` and change the `android:label` value on the `<application` tag to `CarVitals`.
2. Add the packages:
   ```
   flutter pub add flutter_riverpod drift drift_flutter path_provider
   flutter pub add flutter_local_notifications timezone flutter_timezone permission_handler image_picker intl share_plus csv
   flutter pub add --dev drift_dev build_runner
   ```
3. Open pubspec.yaml and register the catalog file. Find the flutter section and make it look like this, keeping the indentation exact:
   ```yaml
   flutter:
     uses-material-design: true
     assets:
       - assets/vehicle_catalog.json
   ```
4. Generate the database code:
   ```
   dart run build_runner build
   ```
   If this prints errors, copy the full text and send it to Claude so the code can be fixed. The app will not compile until this step succeeds.

What each package does:

- **flutter_riverpod**: state management
- **drift, drift_flutter, path_provider**: the local database and where it is stored
- **flutter_local_notifications, timezone, flutter_timezone**: scheduling reminders at the right local time
- **permission_handler**: asks for notification permission
- **image_picker**: receipt photos
- **intl**: date and currency formatting
- **share_plus, csv**: export service history
- **drift_dev, build_runner**: generate the database code

Use `dart run build_runner watch` to regenerate automatically while you work.

### Step 4: Set up your Samsung (one time)

1. Settings > About phone > Software information.
2. Tap Build number 7 times, entering your PIN if asked.
3. Settings > Security and privacy > Auto Blocker. Turn it off, or turn off both of these options inside it: block commands and software updates by USB cable, and block installation of unauthorized apps. If you skip this, USB debugging will say it is blocked by Auto Blocker.
4. Settings > Developer options > turn on USB debugging.

You can turn Auto Blocker back on after you are done. The installed app keeps working. Turn it off again whenever you install an update from your computer.

### Step 5: Run it on the phone

1. Plug the phone into your computer with a data cable. Some cables only charge.
2. Tap Allow on the "Allow USB debugging?" prompt on the phone.
3. Check the phone is detected:
   ```
   flutter devices
   ```
4. Run the app:
   ```
   flutter run
   ```
   Or press F5 in VS Code and pick your phone from the device selector in the bottom right. The first build takes several minutes.

While it runs, press r in the terminal for a hot reload and R for a full restart.

Wireless option: in Developer options, turn on Wireless debugging, tap Pair device with pairing code, then run:

```
adb pair <ip>:<pairing port>
adb connect <ip>:<port>
```

### Step 6: Install it so it works without the cable

```
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```

Or copy build/app/outputs/flutter-apk/app-release.apk to the phone and tap it. Samsung will ask you to allow installs from that app. Say yes once.

If the adb command is not found, it lives in the Android SDK folder under platform-tools. Flutter's own tools work without it, so `flutter install` is another option:

```
flutter install
```

### Step 7: Update the app on your phone later

When the code changes (you pull new commits, or something was fixed):

1. Get the latest code: `git pull`
2. If pubspec.yaml changed: `flutter pub get`. If tables changed: `dart run build_runner build --delete-conflicting-outputs`.
3. Turn Auto Blocker off again, plug in the phone, tap Allow.
4. Raise the version in pubspec.yaml, for example from `1.0.0+1` to `1.0.1+2`. The number after the plus must always go up.
5. Install over the old copy, which keeps your data:
   ```
   flutter build apk --release
   adb install -r build/app/outputs/flutter-apk/app-release.apk
   ```

Release builds are signed with your own key. `android/key.properties` (git ignores it) holds the password and points at the `.jks` file, which lives outside the repo. Without that file a release build is left unsigned and will not install. Keep using the same key: Android refuses an update signed with a different one, and the only fix is uninstalling, which deletes your data. Keep copies of the `.jks` file and its password somewhere safe, and never commit them.

To check speed, run `flutter run --profile` on the phone. Debug mode is slow on purpose.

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
README.md      setup and install
DESIGN.md      look, widgets, mileage plan, animation and performance
PLAN.md        build phases and which model to use
CLAUDE.md      rules for working in this repo
docs/mockups/  the mockups the app must match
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

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Phone not listed in flutter devices | Try another cable, replug, tap Allow again, or in Developer options choose Revoke USB debugging authorizations and replug |
| USB debugging blocked by Auto Blocker | Step 4, item 3 |
| flutter doctor says Android licenses not accepted | Run flutter doctor --android-licenses and press y |
| flutter doctor says cmdline tools missing | Android Studio > SDK Manager > SDK Tools > Android SDK Command line Tools |
| Build or Gradle errors after upgrading Flutter | flutter clean, then flutter pub get, then try again |
| build_runner errors | Send the full error text to Claude |
| Catalog is empty or missing in the app | Check the assets entry in pubspec.yaml, then uninstall the app from the phone and run it again, because the catalog is only loaded the first time the database is created |
| Reminders late or never firing on Samsung | Settings > Apps > the app > Battery > Unrestricted, and remove it from Sleeping apps |

## Quick command list

| Command | What it does |
| --- | --- |
| flutter doctor | Checks your setup |
| flutter devices | Lists connected phones |
| flutter run | Installs a debug build and runs it |
| dart run build_runner build | Generates database code |
| flutter pub get | Installs packages after editing pubspec.yaml |
| flutter build apk --release | Builds an installable APK |
| flutter clean | Clears build files when things act weird |
| python3 tools/build_catalog.py | Rebuilds the vehicle catalog JSON after editing data/catalog.txt |
