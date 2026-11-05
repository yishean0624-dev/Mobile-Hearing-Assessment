# Install the development tools

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf8102a775f3481a47a2c8?pvs=204). Source application commit: `e63a88f`.

1. Install Git, which records source-code changes. Follow its installer prompts.
2. Install Flutter SDK using [Flutter's instructions](https://docs.flutter.dev/install).
   The SDK is a folder of development tools, not the hearing app itself.
3. Add Flutter's bin folder to PATH as the official guide explains. PATH tells
   Windows where commands live. Close and reopen your terminal afterward.
4. Install Android Studio and Android tools using the
   [official Android setup guide](https://docs.flutter.dev/platform-integration/android/setup).
5. Open PowerShell: click Start, type PowerShell and open it. Type
   `flutter --version`, then press Enter. Expected: Flutter and Dart versions.
   The audit used Flutter 3.47.9 and Dart 3.13.7.
6. Type `flutter doctor -v` and press Enter. Doctor checks the installation. Resolve
   Android toolchain errors using its messages and the official guide.
7. Type `flutter doctor --android-licenses`. Read the licenses and accept only
   those you agree to. Run doctor again afterward.

If Flutter is not recognized, reopen PowerShell and check the PATH step. Installing
only an editor plugin is insufficient. Do not change project version constraints
to hide an SDK error. Next: [first run](first-run.md). Technical reference:
[installation](../../installation.md).
