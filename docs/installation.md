# Installation and running

Updated 2026-11-05. Audited app 1.0.0+1, Flutter 3.47.9 stable, Dart 3.13.7.
Use these versions to reproduce the audit before upgrading. Dart constraint:
^3.13.7; lockfile Flutter minimum: 3.44.0. Windows is the audited development host;
Android is the intended assessment target.

## Install tools and open the project

1. Install Git and the Flutter SDK following the official
   [Flutter installation guide](https://docs.flutter.dev/install). Add Flutter's
   `bin` directory to PATH; close and reopen PowerShell.
2. Install Android Studio and Android SDK/platform tools using the official
   [Android setup guide](https://docs.flutter.dev/platform-integration/android/setup).
   Installing the editor's Flutter plugin alone does not install the Flutter SDK.
3. Run `flutter --version` then `flutter doctor -v`. Expected: version details and
   diagnostics. Resolve Android toolchain errors before expecting a build.
4. Run `flutter doctor --android-licenses`, read each license, and accept only
   those you agree to. Rerun doctor to verify the resulting toolchain status.
5. Open the existing folder in VS Code/Android Studio. Choose the folder containing
   `pubspec.yaml`, not just `android/`. Do not generate a replacement project.
6. In the editor terminal run:

   ```powershell
   flutter pub get
   flutter analyze
   flutter test
   ```

   Expected: resolved dependencies and test results. Analysis currently reports
   inherited findings; [validation](validation.md) records the count and limits.

For a fresh checkout after publication:

```powershell
git clone https://github.com/YongJun1020/Mobile-Hearing-Assessment.git
cd Mobile-Hearing-Assessment
flutter pub get
```

## Connect an Android phone

1. Find About phone and tap Build number repeatedly to enable Developer options.
   Menus vary by manufacturer.
2. Enable USB debugging. Connect a USB data cable, unlock the phone, and approve
   this computer's debugging prompt if you trust it.
3. Run `flutter devices`. Expected: an Android entry with an ID. If missing, check
   cable, USB mode, debugging prompt, and manufacturer drivers.
4. Run `flutter run -d <android-device-id>`, replacing the placeholder. After a
   successful launch, expect demo login. Login opens the dashboard without checking
   credentials. Use synthetic profile details only.
5. `flutter build apk --debug` attempts a debug APK at
   `build/app/outputs/flutter-apk/app-debug.apk`.

An emulator can check navigation but cannot establish headphone calibration or
stereo performance. No Android device was connected during the audit.

## Assessment blockers

- Requested WAV assets are absent and undeclared. Recover approved originals,
  verify provenance/checksums, and bundle them in a separate reviewed change.
  Do not substitute arbitrary research stimuli. See [audio](audio-calibration.md).
- Android lacks RECORD_AUDIO and an explicit runtime permission flow. The
  [noise_meter documentation](https://pub.dev/packages/noise_meter) requires
  microphone integration. Correct declarations, permission/error handling, and the
  valid-reading gate together with tests; this extraction does not fix them.
- Clinical wording and dB HL labels in the UI lack measurement evidence. A
  successful launch/build does not establish calibrated output.

Before research assessments, verify stimuli, microphone behavior, output limits,
routing, calibration and protocol. See [troubleshooting](troubleshooting.md).

## Android configuration

Java/JVM target 17, AGP 9.1.0, declared Kotlin plugin 2.4.0, Gradle 9.3.1. SDK/NDK
levels come from Flutter. Release uses debug signing and an example application
ID; production distribution is not configured. Local SDK paths belong in ignored
`android/local.properties`.
