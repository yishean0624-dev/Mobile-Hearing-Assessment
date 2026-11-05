# English antiphasic Digits-in-Noise (DIN)

Updated 2026-11-05; app 1.0.0+1. **Proposed, not implemented.**

## Current state

There is no DIN screen, corpus, speech/noise mixer, phase-inversion pipeline,
response keypad, signal-to-noise ratio (SNR) staircase, speech reception threshold
(SRT) estimator, DIN record, or combined PTA/DIN workflow. FS uses pulsed tones
and narrowband/notched noise; `_p70` filenames do not establish antiphasic speech.

DIN asks listeners to recognize spoken digits in noise. SNR describes speech level
relative to noise. SRT summarizes a defined recognition point under a protocol.
Antiphasic playback needs a specified left/right phase relationship; balance alone
does not generate or verify that relationship.

## Protocol decisions required before implementation

| Decision | Required specification, currently unresolved |
| --- | --- |
| Speech | Speaker/accent, digit set, license, recording conditions, checksums |
| Trials | Single digits/sequences, randomization, repeats, practice and scoring unit |
| Noise | Spectrum, duration, ramps, normalization, fixed/variable level |
| Binaural condition | Speech/noise phase relation, common clock, channel mapping |
| Adaptation | Starting SNR, step schedule, bounds, reversals and stopping |
| SRT | Target recognition definition, included trials, estimation and exclusions |
| Safety | Calibrated limits, clipping control, allowed devices/headphones |
| Reproducibility | Seed, corpus/protocol version, trial sequence and output setup |
| Combined assessment | Order, retries, interruption/resume, partial results |
| Validation | Comparator, repeatability, inclusion criteria and analysis plan |

No approved trial count, numeric SNR steps, or SRT formula was supplied. Agree
these with the supervisor and protocol rather than treating arbitrary defaults
as research methodology.

## Proposed code and data

When implemented, use `features/din/domain/` for scoring/adaptation/SRT,
`data/` for corpus/configuration/storage, and `presentation/` for practice,
trials/keypad/progress. These paths are proposed, not empty folders in this change.
Audio infrastructure must render synchronized stereo with versioned configuration.
A combined assessment controller should preserve separate PTA and DIN measures
and partial-session status instead of an unexplained composite score.

A future record should retain protocol/stimulus/calibration versions, expected
and entered digits, correctness, trial SNRs, sequence/seed, response timing,
exclusions, SRT, device and audio route. Current SQLite has no DIN contract;
plan migration while preserving legacy records.

## Acceptance evidence to obtain

- Unit tests for deterministic SNR transitions, bounds, scoring, SRT references.
- Renderer checks for phase/polarity, timing, routing, levels and clipping.
- Physical output verification with intended phone/headphones.
- Asset failure, permission denial, interruptions, route changes, partial saves.
- Approved research validation, distinguishing simulation, bench, usability, and
  participant findings. None of these DIN checks is completed here.

See [architecture](architecture.md), [calibration](audio-calibration.md),
[validation](validation.md), and [data dictionary](data-dictionary.md).
