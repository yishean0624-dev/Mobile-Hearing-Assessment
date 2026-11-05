# Validation and verification record

Date: 2026-11-05 (Asia/Kuala_Lumpur). App: 1.0.0+1. Flutter 3.47.9 stable,
Dart 3.13.7, Windows development host. This is software verification, not clinical
validation. See [audit](project-audit.md) for baseline findings.

## Notion deployment verification — 2026-11-05

Documentation-only deployment: no application code, algorithms, dependencies or
platform configuration changed. Published and read back 20 pages in the selected
Notion workspace. Page ancestry, source commit references, links, absence of
pending/draft content and both visual embeds were checked. The publication map
and maintenance procedure are in the [Notion register](notion/README.md).

The uploaded guide has manual navigation, assessment-flow and code-map views.
Local browser checks passed all views at 1100, 390 and 320 pixels, keyboard tab
navigation and JavaScript exceptions (zero). Desktop/mobile screenshots and light
theme were inspected. Notion’s authenticated renderer was not screen-captured.

After documentation updates: 141 local Markdown links passed, `flutter test`
passed all 10 tests, and `flutter analyze` returned the same 24 inherited findings
(exit 1). Application source preservation checks still passed. The Android APK
was not rebuilt for this documentation-only change; the earlier build is below.

## Executed checks

| Check | Baseline | After extraction |
| --- | --- | --- |
| flutter analyze | Exit 1; 24 findings, no compile errors | Same 24 inherited findings; no compile errors |
| First extraction analysis | Not applicable | Same 24 findings |
| flutter test | No test files | Final outcome recorded below |
| flutter build apk --debug | Not rerun on untouched snapshot | Passed; debug APK generated |
| flutter devices | No Android device; Windows/Chrome/Edge only | Physical Android assessment not run |
| Class preservation | Single 2,483-line source | 28 original classes retained; app route map relocated |

Analyzer findings: 1 unused-element warning and 23 info findings: 8 deprecated
withOpacity calls, 7 unbraced loop bodies, 3 async BuildContext uses, 2 identifier
names, 2 forEach style findings and 1 string-interpolation suggestion. They are
not suppressed or silently reported as a clean analysis pass.

The Android build emitted an SDK XML-version warning and a Java native-access
warning, then completed successfully. Output:
`build/app/outputs/flutter-apk/app-debug.apk` (generated/ignored).
An APK can compile while missing runtime assets and permissions; this does not
establish a functioning hearing test on a phone.

## Automated regression scope

`test/pta/domain/gaussian_process_test.dart` checks prior uncertainty, RBF scale,
regularization against a closed-form single-point reference, initial candidate
selection, and a known matrix inverse. These characterize existing numerical
behavior without approving its scientific interpretation.

`test/app_navigation_test.dart` checks demo login and both assessment cards,
signup/dashboard navigation, local profile preference saving and logout,
synthetic history → score → report → exit navigation, and FS report differences.
Preferences are mocked; synthetic records are supplied in memory. SQLite startup,
live microphone, playback, and end-to-end threshold collection are not exercised.

The first test run had 9 passes and 1 test assertion failure: the history title
and bottom navigation both display Test History. The assertion was corrected to
expect the existing two labels and preserved record. This required no app change.

Final `flutter test` run: **10 passed, 0 failed**, exit 0. Subsequent
`flutter analyze` still returned exit 1 with the same 24 inherited findings.

## Structural preservation and repository checks

Before formatting, extraction asserted verbatim retention of all 28 original
class declarations across stages, except the explicit route-map relocation in
HearingTestApp. After formatting, a lexical comparison confirmed the same class
token sequences, startup body, translation helper and mode enum. This comparison
ignores whitespace/comments while retaining string literal content.

All local application imports and 132 local Markdown links across the 33 authored
documentation files passed filesystem checks. `git check-ignore -v AGENTS.md`
matched the root ignore rule; `git ls-files AGENTS.md` returned nothing. The local
instruction file exists and was read. It has no prior local Git history because
this directory was not a repository. README, ignore rules and docs are staged for
tracking; local snapshots/build output/configuration/databases are excluded.
The staged-file review found no configured credential patterns, private-data
paths or non-example emails after reviewing Apple `@2x.png`/`@3x.png` filenames
as image metadata rather than email addresses. Only existing platform icon/image
binaries are included; no participant records or research assets are staged.
Pure relocation checks establish selected software properties, not runtime
behavior on every target.

## Not executed / no evidence supplied

- Physical Android launch and significant screen review, denial/retry, lifecycle,
  route changes, delayed playback after exit, or full PTA/FS sessions.
- Verified asset loading, waveform spectra, amplitude, channel routing, masking
  crossover assumptions, DIN phase, clipping, or synchronized audio.
- Calibration measurements, independent comparator sessions, test/retest metrics,
  clinical sensitivity/specificity, reliability or approved participant validation.
- DIN/SRT/combined-workflow tests, because those features do not exist.

## Proposed research validation plan

1. Agree and version the methodology and acceptance criteria with the supervisor.
2. Resolve stimuli, permission, valid-reading and lifecycle blockers with regression
   cases; test storage failures and malformed legacy records.
3. Obtain bench calibration/routing evidence for each supported configuration.
4. Run deterministic algorithm simulations and edge cases separately from acoustic
   verification. Review discrepancies documented in [PTA](pta-algorithm.md).
5. Conduct usability and approved research comparison/repeatability studies under
   the applicable protocol. Keep identifiable source records private.
6. Report completed measurements and uncertainty against predeclared criteria.
   Passing UI tests alone cannot establish clinical validity.
