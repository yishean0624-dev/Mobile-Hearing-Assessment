# Incremental restructuring plan

Prepared from the [baseline audit](project-audit.md), 2026-11-05. All original
classes remain. Module extraction changes imports and ownership, not algorithms.

## File-by-file first stage

Every row below was originally part of `lib/main.dart`.

| Destination under lib/ | Existing declarations moved | Gate |
| --- | --- | --- |
| main.dart | Flutter binding, storage init, runApp only | Preserve startup order |
| app/app.dart | HearingTestApp and existing theme | Same home and routes |
| app/router/app_router.dart | signup/dashboard route builder map | Navigation regression tests |
| core/services/global_settings.dart | GlobalSettings notifiers | Same defaults |
| core/storage/storage_manager.dart | StorageManager, globalTestHistory | Same keys/order/save behavior |
| core/storage/database_helper.dart | DatabaseHelper | Same DB path, version, SQL and JSON |
| core/utils/app_translations.dart | t and AppTranslations | Same fallback and dictionary |
| core/audio/ambient_noise_service.dart | AmbientNoiseService | Same stream and 45 constant |
| features/auth/data/auth_service.dart | AuthService demo | Remains a stub |
| features/auth/presentation/login_screen.dart | LoginScreen | Same login navigation |
| features/auth/presentation/signup_screen.dart | SignUpScreen | Same registration navigation |
| features/auth/presentation/profile_screens.dart | ProfileTab, EditProfileScreen/state, LanguageScreen/state | Same preferences behavior |
| features/assessment/presentation/dashboard_screen.dart | DashboardScreen/state | Same tab order |
| features/assessment/presentation/home_tab.dart | HomeTab | Same two assessment cards |
| features/assessment/presentation/noise_check_screen.dart | NoiseCheckScreen/state | Same ambient gate, including known risks |
| features/pta/domain/test_mode.dart | TestMode enum | standard/fsTest unchanged |
| features/pta/domain/matrix.dart | Matrix | Same method bodies |
| features/pta/domain/gaussian_process.dart | GaussianProcess | Same kernel and regularization |
| features/pta/presentation/unified_audiometry_screen.dart | UnifiedAudiometryScreen/state | Same entire staircase/masking/FS/save implementation |
| features/results/presentation/history_tab.dart | HistoryTab | Same records and navigation |
| features/results/presentation/score_gauge_screen.dart | ScoreGaugeScreen | Same score display/report route |
| features/results/presentation/widgets/gauge_painter.dart | GaugePainter | Shared by history and score |
| features/results/presentation/clinical_audiogram_screen.dart | ClinicalAudiogramScreen | Same table calculations |
| features/results/presentation/widgets/audiogram_painter.dart | AudiogramPainter | Same chart rendering |

## Execution gates

1. Audit, preserve a local ignored source snapshot, inspect remote, create local
   instructions/ignore rules, and document findings before moving application code.
2. Extract core services/storage/translations and pure math. Compare each moved
   declaration to the snapshot and analyze before moving screens.
3. Extract screens and app routing. Compare all declaration bodies to the snapshot,
   format, analyze, and run regression tests. Do not suppress inherited findings.
4. Attempt Android debug build and record device availability, missing assets,
   and any environmental blockers. Publish only reviewed nonconfidential source/docs.

## Deferred stages (not implemented)

1. Fix permission/valid-reading/lifecycle/audio failures separately with reproduction
   cases. Acquire approved original stimuli and document checksums before bundling.
2. Characterize threshold transitions and saved results, then extract a PTA
   application controller, pure threshold/masking rules, and a results repository.
   Preserve current behavior first. Correct methodological discrepancies in a
   separate change with research approval and algorithm-specific tests.
3. Extract versioned calibration and an audio adapter after agreeing measurement
   procedures. Preserve legacy record readability with an explicit migration plan.
4. Specify English antiphasic DIN protocol before implementing domain/data/UI
   layers. Add reproducible stimulus/configuration records and stereo verification.
5. Introduce combined assessment state and combined results only after standalone
   PTA/DIN workflows are tested. Do not repurpose the existing FS battery as DIN.

Create directories only when they contain real code. Auth has presentation/data;
PTA has presentation/domain; results currently has presentation; persistence remains
shared core infrastructure. This is a foundation, not complete layer separation.
