# Open the project and run it on Android

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf819992cdffc7d63e3fc4?pvs=204). Source application commit: `e63a88f`.

1. Open VS Code or Android Studio. Choose Open Folder/Open and select the existing
   project folder containing `pubspec.yaml`. On the audited computer this was
   `D:\YS\mobile_hearing_app`. Your copy may be elsewhere.
2. Open the editor's Terminal panel. This is where you type commands. Check that
   its current folder is the project root, then run `flutter pub get`. Expected:
   dependencies resolve successfully.
3. On the Android phone, enable Developer options by repeatedly tapping Build
   number under About phone; menus vary. Enable USB debugging.
4. Connect a data cable, unlock the phone, and approve the debugging prompt if you
   trust this computer.
5. Type `flutter devices` in the project terminal. Find the Android row and its ID.
   Windows, Chrome or Edge rows are not Android phones.
6. Type `flutter run -d YOUR_DEVICE_ID`, replacing YOUR_DEVICE_ID with the actual
   ID, then Enter. Expected after a successful build/launch: demo login.
7. Tap Login to reach the dashboard. Use synthetic profile details. Press `q` in
   the run terminal to stop the development run when finished.

If no phone appears, check cable, phone authorization and USB debugging. A successful
launch does not mean hearing assessment is ready: audio assets and microphone
integration remain unresolved. No Android screen captures were available, so this
manual describes expected screens rather than claiming screenshot verification.
See [FAQ](../07-troubleshooting-and-faq.md) and [technical setup](../../installation.md).
