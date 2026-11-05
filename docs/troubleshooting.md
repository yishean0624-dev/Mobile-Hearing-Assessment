# Troubleshooting

Updated 2026-11-05; app 1.0.0+1. Start with [installation](installation.md).

| Symptom | What to check / expected next result |
| --- | --- |
| flutter is not recognized | Install Flutter SDK, put bin on PATH, reopen terminal; flutter --version should print versions |
| Dart constraint fails | Use audited Dart 3.13.7 / compatible Flutter; do not lower constraints to mask incompatibility |
| No Android device | Check data cable, USB debugging/authorization, drivers; flutter devices should list Android |
| Toolchain/build failure | Run flutter doctor -v; retain first actual error and tool versions; do not blindly upgrade Gradle/plugins |
| SDK XML warning | Align Android Studio/SDK command-line tools when scheduling toolchain maintenance; the audited debug build still succeeded |
| Blank screen before login | Storage init precedes runApp; inspect platform/database/preferences exception; desktop/web support is unverified |
| Mic required / microphone error | Android permission declaration/runtime flow are missing; fix integration with denial and valid-reading tests |
| Quiet check passes without readings | Initial _db is 0 and timer does not require valid samples; known gate defect, not a verified quiet environment |
| Tone never plays / unable to load asset | Stimuli and asset declarations are absent; recover approved WAV files, do not substitute arbitrary sounds |
| Playback continues or setState after dispose | Delayed callbacks/awaits lack cancellation/mounted guards; record steps/device/logs for a separate lifecycle fix |
| Google login works without an account | Demo service always returns true after one second; real authentication is not implemented |
| Another language still shows English | Only English dictionary exists; other options fall back |
| Report title shows audiometry_report | That translation key is missing from the English dictionary |
| History disappears on another phone | Storage is device-local with no cloud sync; no participant/account scope |
| Logout retains results | Current behavior; logout navigates without deleting profile/history |
| Analyzer exits nonzero | Baseline has 24 inherited findings; compare with validation.md rather than suppressing rules |
| Values look like clinical dB HL | Labels do not establish calibration; see audio-calibration.md |
| No DIN option | DIN and combined assessment are proposed, not hidden completed features |
| Git dubious ownership | Sandbox/user ownership differs; use a command-scoped safe.directory for this verified path rather than disabling checks globally |
| Notion identity lookup fails | Keep local drafts; reconnect intended account/workspace and verify it before publishing |

## Collect a useful issue report

Record app commit (`git rev-parse HEAD`), Flutter/Dart versions, phone model/OS,
audio route/headphones, selected mode, exact reproduction steps, expected/actual
behavior and sanitized error text. Screenshots should use synthetic profile/results.
No screenshots were available for this audit. Do not attach participant records,
databases, consent forms, tokens or private research logs to public issues.

## Safe Git recovery

Before pushing: inspect `git status`, `git remote -v`, and
`git ls-remote --symref origin HEAD`. If the remote gains commits while preparing
this initial project, stop publishing and fetch/review them. If histories are
unrelated, keep a backup, compare the remote checkout, then choose a reviewed
integration or PR path. Never force-push, reset away work, delete branches, or
automatically use allow-unrelated-histories to make an error disappear.
