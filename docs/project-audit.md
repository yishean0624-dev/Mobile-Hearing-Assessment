# Project audit

Audited 2026-11-05, app 1.0.0+1, before modular extraction. This report describes
source inspection, not proof of acoustic performance. See [validation](validation.md)
for executed checks and [restructuring plan](restructuring-plan.md) for the moves.

## Baseline inventory

- All application code: `lib/main.dart`, 2,483 lines. SHA-256 before editing:
  `a8deb35cd9a613cf0e05f9baf2898a4b2e6b538e8171f5baf34fdcddfade06d2`.
- `pubspec.yaml`: version 1.0.0+1, Dart ^3.13.7, Material icons enabled;
  no active asset declarations. No assets directory or WAV files found.
- `test/` was empty. Platform runner test templates are not assessment tests.
- Android uses Kotlin DSL, Java/JVM 17, AGP 9.1.0, Kotlin plugin declaration 2.4.0,
  Gradle wrapper 9.3.1, and Flutter-provided SDK levels. Application ID and namespace
  are `com.example.mobile_hearing_app`. MainActivity only extends FlutterActivity.
- Release configuration uses debug signing. Main Android manifest has no
  RECORD_AUDIO declaration. iOS Info.plist has no microphone usage description.
- iOS, macOS, Windows, Linux, and web scaffolding exists. This does not establish
  full app support: database and microphone integrations require platform validation.
- `analysis_options.yaml` enables flutter_lints and excludes platform/build folders.
  Nothing in this work upgrades dependencies or platform build configuration.

## Dependencies used by the source

| Dependency constraint | Actual use |
| --- | --- |
| Flutter SDK | Widgets, themes, navigation, animations, notifiers |
| cupertino_icons ^1.0.8 | Declared; no direct use in application source |
| font_awesome_flutter ^11.0.0 | Google icon on demo login |
| shared_preferences ^2.5.6 | Name, email, language on this device |
| audioplayers ^6.8.1 | Two looping tone/mask players with balance controls |
| sqflite ^2.4.5 | Local history table and JSON payload |
| path ^1.9.1 | Database path joining |
| noise_meter ^6.0.0 | Mean microphone decibel stream |
| flutter_test SDK; flutter_lints ^6.0.0 | Test and analysis tooling |

Keep `pubspec.lock` for resolved versions. Installed SDK at audit: Flutter 3.47.9
stable, Dart 3.13.7. Lockfile requires Flutter >=3.44.0.

## Feature status

| Feature | Implemented behavior | Verification boundary |
| --- | --- | --- |
| Login / registration | Forms navigate to dashboard without validating or storing credentials | Demo only; no account security |
| Google sign-in | Delays one second and returns true | Stub; no OAuth or provider connection |
| Dashboard | Home, History, Profile; Standard and FS cards | Source present; regression tests added during extraction |
| Ambient check | Mean level <=45 increments progress for approximately five seconds | Missing permission setup; calibration and device behavior unverified |
| PTA | Practice, left/right tests, adaptive frequency ordering, normalized-volume staircase | Audio missing; no clinical verification |
| Standard masking | Right-ear-only conditional contralateral mask | Acoustic crossover assumptions unverified |
| FS battery | Narrowband then notched-noise phases, both ears, pulsed tones | Existing feature, distinct from DIN; audio missing |
| DIN / SRT | No implementation, digits, noise mixer, SNR track, or SRT estimator | Planned English antiphasic feature |
| Combined PTA/DIN | No coordinator or combined result schema | Planned |
| Results | Score gauge, history, standard audiogram, FS difference table | UI labels overstate demonstrated validation |
| Profile / language | Device-local name/email; language selection persists | Only English dictionary exists; other options fall back |

## Startup, navigation, storage

Startup initializes Flutter bindings, preferences, SQLite, and full history before
calling runApp. A storage exception can prevent the first screen from appearing;
there is no startup error screen. Login is the home route (`/`); `/signup` and
`/dashboard` are named routes. Assessment cards push NoiseCheckScreen, which replaces
itself with UnifiedAudiometryScreen. Completion saves then replaces the assessment
with ScoreGaugeScreen. Reports are pushed from results; Exit pops to `/dashboard`.
Profile edits and language selection save preferences; logout navigates to `/`
without clearing profile or history. Data is device-local and not scoped to an account.

Database `hearing_test.db` version 1 holds a history table with a full JSON result.
Global history is loaded newest first and prepended on save. No backend, encryption,
export, consent workflow, cloud sync, or participant separation is implemented.
See [data dictionary](data-dictionary.md).

## Prioritized findings (preserved for separate fixes)

1. **Missing stimuli:** every tone/noise request references an absent WAV file;
   pubspec has no asset bundle. Actual assessment playback cannot be verified.
2. **Microphone integration:** Android lacks RECORD_AUDIO and Dart has no explicit
   runtime permission workflow; iOS lacks its usage description. The stream error
   callback does not stop the noise-screen progress timer.
3. **False quiet passage risk:** `_db` starts at zero. The screen starts its timer
   when stream subscription succeeds, before requiring a valid reading. An empty
   or failed stream can still progress. This is source-derived, not reproduced on Android.
4. **Lifecycle hazards:** delayed playback and delayed navigation are not cancelled
   on exit. Several awaits are followed by setState/navigation without mounted checks.
   Rapid Yes/No taps can schedule overlapping callbacks. Potential disposed-state
   exceptions or playback after exit require device reproduction.
5. **Scientific mismatch:** the code increments `thresholdConfirmations` on misses
   after reversal, not repeated ascending hits at one level. Linear volume changes
   and post-hoc offsets do not establish the dB values claimed in comments/UI.
   See [PTA algorithm](pta-algorithm.md); no algorithm was corrected here.
6. **Numerical limitations:** Matrix inversion has no pivoting, shape checks, or
   singular-matrix handling. GP has diagonal regularization but does not fit threshold
   amplitudes; its displayed confidence is a heuristic, not measured clinical confidence.
7. **Persistence risks:** initDB's initial handle is not assigned to the static cache,
   so the getter opens it again; plugin handle behavior was not verified. JSON is
   decoded without malformed-record recovery. Saving and startup have no error UI.
8. **Results limitations:** PTA is the mean of all tested frequencies, possibly
   different subsets by ear, not a fixed-frequency clinical PTA. Empty maps could
   cause invalid average conversion. Missing result status can display Good Hearing.
   The score legend's 80 cutoff differs from the stored status threshold of 25.
9. **Maintenance:** deprecated withOpacity calls, an unused `_formatDb`, missing
   `audiometry_report` translation, and undisposed profile controllers. These are
   retained rather than bundled into the extraction.

Baseline `flutter analyze`: exit 1, 24 findings (1 warning, 23 info), no compile
errors. Baseline `flutter test`: no test files. No Android device was connected.
Known issues do not become verified fixes through documentation or code movement.

## Architecture comparison

The baseline couples widgets, state, scientific decisions, audio, persistence,
translations, and navigation in one library. The first extraction gives each
existing responsibility a discoverable file and separates pure GP/matrix code from
Flutter. The PTA widget still owns the staircase, masking, calibration constants,
and completion calculation. Splitting those needs characterization and a separately
reviewed controller/domain migration. No empty DIN or calibration modules are added.

## Git and publication baseline

The supplied directory had no `.git`, so branch, remotes, index, and local history
did not exist. All supplied files are treated as existing user work. An authenticated
`git ls-remote --symref` inspection returned no refs or HEAD on the requested remote:
there was no advertised default branch/history to merge. A new local `main` was
initialized; no reset, force push, branch deletion, or remote overwrite was used.
The remote must be checked again before pushing. Notion identity lookup failed with
an app connection error, so workspace identity could not be verified. Drafts stay local.
