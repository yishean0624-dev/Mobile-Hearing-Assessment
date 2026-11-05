# Architecture

Updated 2026-11-05; app 1.0.0+1. See the [audit](project-audit.md) and
[file-by-file plan](restructuring-plan.md).

## Current responsibilities

`main.dart` initializes Flutter bindings and StorageManager, then starts
HearingTestApp. `app/app.dart` owns theme and home; `app/router/` owns the two named
destinations. Widgets use Navigator/MaterialPageRoute for assessment/results.
No routing dependency is introduced.

`core/services/` holds profile/language notifiers. `core/storage/` owns preferences,
SQLite, and the existing in-memory history. `core/utils/` holds translations.
`core/audio/` wraps ambient readings. The PTA widget still owns stimulus players.

- **auth:** demo login/registration, profile/language presentation and demo data service.
- **assessment:** dashboard, assessment selection, and ambient-check presentation.
- **pta:** pure Matrix/GP/TestMode in domain; existing StatefulWidget engine in
  presentation, including Standard and FS modes.
- **results:** history, score, report, and reusable gauge/audiogram painters.

No empty DIN/calibration/widget modules, repository interfaces, or backend are
created. Core storage is infrastructure. A separate PTA application-state layer
and feature result repositories remain future work.

## Data and control flow

Startup → preferences/SQLite → global notifiers/history → app UI.
Dashboard → ambient check → practice/assessment → normalized thresholds →
legacy offsets/score → StorageManager → SQLite JSON + memory → result UI.

The PTA State object still performs session sequencing, staircase/masking decisions,
and audio calls. GP only ranks frequencies by uncertainty; it does not predict
threshold amplitudes. Existing global mutable state is retained.

## Layer vocabulary and intended boundaries

| Layer | Meaning | Current example | Next proposed boundary |
| --- | --- | --- | --- |
| Presentation | What users see and tap | ScoreGaugeScreen | Reads typed results |
| Application | Coordinates a session | PTA State fields/callbacks | Controller with cancellation |
| Domain | Scientific/application rules | GaussianProcess | Characterized staircase/masking |
| Data/infrastructure | Device/storage access | DatabaseHelper | Result repository/audio adapter |

Dependencies should point from UI/application toward domain and adapters. Domain
should remain free of Flutter/platform channels. This extraction retains static
services and startup behavior instead of adding a dependency-injection framework.

## Preserved contracts

Database filename/version/schema, preference keys, result field names, named
routes, modes, frequencies, stimulus names, volumes, delays, masking, offsets, and
scoring remain unchanged. All original classes are present. App route-map relocation
is the only explicit class-body substitution. Algorithm defects are documented,
not silently repaired. [Validation](validation.md) records verification limits.

Future DIN and combined assessment require an approved protocol, typed versioned
records, reproducible stimuli, and hardware verification. See
[DIN](din-algorithm.md) and [audio/calibration](audio-calibration.md).
