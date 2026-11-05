# Mobile Hearing Assessment

Flutter Android Final Year Project for hearing-assessment research. The prototype
includes Standard Pure-Tone Audiometry (PTA), a Frequency Selectivity (FS) battery,
demo login, local profile/history and reports. English antiphasic Digits-in-Noise
(DIN) and combined PTA/DIN assessment are planned.

Audio assets and microphone handling remain incomplete; calibration and clinical
validation have not been demonstrated.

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
The existing test suite passes; analysis has 24 inherited findings. Full setup,
known blockers and verification details are in Notion.

## Documentation

**Notion is the single source of truth for all detailed documentation.**
GitHub contains source code, tests, configuration and this concise README.

- [Project home](https://app.notion.com/p/40ff7c8ed9cf81b9a6fff8afd2a2a77c)
- [Start Here — installation and first Android run](https://app.notion.com/p/40ff7c8ed9cf8106bfcccb9f3e8be387?pvs=204)
- [Developer Handbook](https://app.notion.com/p/40ff7c8ed9cf81389d39d251b94ee926?pvs=204)
- [Research, algorithms and validation](https://app.notion.com/p/40ff7c8ed9cf8156869bd023cd96eda1?pvs=204)
- [Visual Project Guide](https://app.notion.com/p/40ff7c8ed9cf8153a5e6e009ae468f50?pvs=204)
- [Complete documentation index](https://app.notion.com/p/40ff7c8ed9cf814d82afd95638f3f499?pvs=204)

Notion links require access to the project workspace. Use synthetic data for
development; keep participant records, consent forms, databases and secrets private.
