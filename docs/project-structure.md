# Project structure

Updated 2026-11-05; app 1.0.0+1. Every moved declaration is listed in the
[restructuring plan](restructuring-plan.md).

```text
lib/
  main.dart
  app/
    app.dart
    router/app_router.dart
  core/
    audio/ambient_noise_service.dart
    services/global_settings.dart
    storage/database_helper.dart
    storage/storage_manager.dart
    utils/app_translations.dart
  features/
    auth/
      data/auth_service.dart
      presentation/{login_screen,signup_screen,profile_screens}.dart
    assessment/presentation/
      dashboard_screen.dart
      home_tab.dart
      noise_check_screen.dart
    pta/
      domain/{test_mode,matrix,gaussian_process}.dart
      presentation/unified_audiometry_screen.dart
    results/presentation/
      history_tab.dart
      score_gauge_screen.dart
      clinical_audiogram_screen.dart
      widgets/{gauge_painter,audiogram_painter}.dart
test/
  app_navigation_test.dart
  pta/domain/gaussian_process_test.dart
docs/
  technical Markdown documents
  notion/                       # Unpublished beginner manual drafts
android/                        # Intended Android runner
ios/ macos/ linux/ windows/ web/ # Other existing runners; app support unverified
pubspec.yaml                    # Constraints and Flutter configuration
pubspec.lock                    # Resolved dependencies
analysis_options.yaml           # Analyzer configuration
```

Braces abbreviate several real filenames. `build/` and `.dart_tool/` are generated
and ignored. `android/local.properties` contains ignored local SDK paths. There
is no assets directory or bundled assessment audio.

For visible result text, open results presentation; for threshold tracking, the
PTA screen; for frequency selection, GP domain; for disk records, core storage.
A file's new location does not mean every responsibility inside it is separated.
