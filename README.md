# Mobile Hearing Assessment

Flutter Android Final Year Project for hearing-assessment research.

The existing prototype contains Standard Pure-Tone Audiometry (PTA), a two-phase
Frequency Selectivity (FS) battery, ambient-noise screening, local profile/history,
and result charts. Login is a demo. English antiphasic Digits-in-Noise (DIN) and
combined PTA/DIN assessment are **planned**. Missing audio assets and microphone
setup currently prevent verified end-to-end assessment. Calibration and clinical
validation have not been demonstrated.

## Run and test

Audited toolchain: Flutter 3.47.9 / Dart 3.13.7; app 1.0.0+1. From this folder:

```powershell
flutter doctor -v
flutter pub get
flutter devices
flutter run -d <android-device-id>
flutter analyze
flutter test
flutter build apk --debug
```

Replace `<android-device-id>` with an ID from `flutter devices`. See
[installation](docs/installation.md) for setup and blockers and
[validation](docs/validation.md) for actual check results and inherited findings.
Other platform runners are present; complete app support has not been verified.

## Application navigation

Demo Login / Create Account → Dashboard → Standard Audiometry or FS Test Battery
→ noise check → practice → left/right assessment → score → report.
Dashboard tabs also open History and Profile. History opens saved reports. Logout
returns to demo login and retains this device's profile/history.

## Documentation

- [Audit](docs/project-audit.md) · [restructuring plan](docs/restructuring-plan.md)
- [Architecture](docs/architecture.md) · [project structure](docs/project-structure.md)
- [PTA and masking](docs/pta-algorithm.md) · [DIN proposal](docs/din-algorithm.md)
- [Audio and calibration](docs/audio-calibration.md) · [data dictionary](docs/data-dictionary.md)
- [Validation](docs/validation.md) · [troubleshooting](docs/troubleshooting.md)
- [Development guide](docs/development-guide.md) · [changelog](CHANGELOG.md)
- [Published Notion manual and visual guide](docs/notion/README.md)

GitHub Markdown is the authoritative technical reference. The beginner manual is
[published in Notion](https://app.notion.com/p/40ff7c8ed9cf81b9a6fff8afd2a2a77c),
with seven sections and an interactive visual guide. Use synthetic data for
development; never commit participant records, consent forms, databases, or credentials.
