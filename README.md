# Auricheck

Flutter Android Final Year Project for hearing-assessment research. The prototype
includes Standard Pure-Tone Audiometry (PTA), a Frequency Selectivity (FS) battery,
local participant records, history and reports. English antiphasic Digits-in-Noise
(DIN) and combined PTA/DIN assessment are planned.

Pure tones and narrowband masking files are bundled; FS pulsed tones and notched-noise files are still missing. Permission handling, fresh-reading checks
and playback cleanup are implemented but still require physical-device verification.
Calibration and clinical validation have not been demonstrated.

## Setup and checks

Audited toolchain: **Flutter 3.47.9 / Dart 3.13.7**. App version: **1.0.0+1**.
Install Flutter and Android tooling, open this project folder, then run:

```powershell
flutter doctor -v
flutter pub get
flutter devices
flutter run -d <android-device-id>
flutter analyze
flutter test
```

Replace `<android-device-id>` with the Android ID shown by `flutter devices`.
The test suite passes; analysis still reports inherited findings. Full setup,
known blockers and verification details are in Notion.

## Finding the code

- `lib/main.dart` starts the app; `lib/app/` connects its screens.
- `lib/pages/` contains complete screens, with one clearly named file per page.
- `lib/widgets/` contains smaller UI pieces, meters, and chart painters.
- `lib/logic/` contains participant models and hearing-test calculations.
- `lib/data/` handles participant records, calibration drafts, preferences and assessment-history storage.
- `lib/core/` holds shared audio, device access, sessions, settings, translations and calibration infrastructure.
- `test/` groups checks under `app`, `features`, `core`, and `calibration`;
  `support` contains simulated audio/microphones used by those checks.
  Run all checks with `flutter test`; these files are development checks,
  not extra tests a participant must complete.

## Documentation

**Notion is the single source of truth for all detailed documentation.**
GitHub contains app source code, configuration and this concise README.
Automated checks are kept locally in the Git-ignored `test/` folder; a fresh
clone does not include the local test suite.

- [Project home](https://app.notion.com/p/40ff7c8ed9cf81b9a6fff8afd2a2a77c)
- [Start Here — installation and first Android run](https://app.notion.com/p/40ff7c8ed9cf8106bfcccb9f3e8be387?pvs=204)
- [Developer Handbook](https://app.notion.com/p/40ff7c8ed9cf81389d39d251b94ee926?pvs=204)
- [Research, algorithms and validation](https://app.notion.com/p/40ff7c8ed9cf8156869bd023cd96eda1?pvs=204)
- [Visual Project Guide](https://app.notion.com/p/40ff7c8ed9cf8153a5e6e009ae468f50?pvs=204)
- [Complete documentation index](https://app.notion.com/p/40ff7c8ed9cf814d82afd95638f3f499?pvs=204)

Notion links require access to the project workspace. Use synthetic data for
development; keep participant records, consent forms, databases and secrets private.
