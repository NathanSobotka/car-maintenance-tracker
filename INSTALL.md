# Install guide: from this repo to your Samsung phone

Follow the steps in order. Everything runs on your own computer, not in the cloud session.

Until the app screens are built, the app opens to Flutter's default demo page. That still proves the whole install works.

## Step 1: Get the code onto your computer

Pick one.

**Option A: GitHub**

After the repo is pushed:

```
git clone https://github.com/YOUR_USERNAME/car-maintenance-tracker.git
cd car-maintenance-tracker
```

**Option B: zip file**

Unzip the folder somewhere easy, like your Documents folder, then open a terminal in it.

## Step 2: Install the tools (one time)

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

### Android Studio setup

1. Open Android Studio once and finish the setup wizard so it downloads the Android SDK.
2. Open Settings (or Preferences on Mac) > Languages and Frameworks > Android SDK > SDK Tools tab.
3. Tick Android SDK Command line Tools (latest) and click Apply.
4. Windows only: install the Samsung USB driver from https://developer.samsung.com/android-usb-driver

### VS Code extensions

Open VS Code, go to the Extensions panel, and install:
- Flutter (this also installs Dart)
- Error Lens (optional, shows errors inline)

### Check everything

```
flutter doctor
flutter doctor --android-licenses
```

Press y to accept each license. Run `flutter doctor` again and fix anything with a red X before moving on. A missing Chrome or Visual Studio warning is fine, since this app only targets Android.

## Step 3: Finish the project setup (one time)

Run these inside the repo folder.

1. Create the Android files around the existing code:
   ```
   flutter create . --org com.yourname --platforms android --project-name car_tracker
   ```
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

## Step 4: Set up your Samsung (one time)

1. Settings > About phone > Software information.
2. Tap Build number 7 times, entering your PIN if asked.
3. Settings > Security and privacy > Auto Blocker. Turn it off, or turn off both of these options inside it: block commands and software updates by USB cable, and block installation of unauthorized apps. If you skip this, USB debugging will say it is blocked by Auto Blocker.
4. Settings > Developer options > turn on USB debugging.

You can turn Auto Blocker back on after you are done. The installed app keeps working. Turn it off again whenever you install an update from your computer.

## Step 5: Run it on the phone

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

## Step 6: Install it so it works without the cable

```
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```

Or copy build/app/outputs/flutter-apk/app-release.apk to the phone and tap it. Samsung will ask you to allow installs from that app. Say yes once.

If the adb command is not found, it lives in the Android SDK folder under platform-tools. Flutter's own tools work without it, so `flutter install` is another option:

```
flutter install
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
