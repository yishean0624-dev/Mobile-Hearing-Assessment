# Project status and glossary

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf815c9385d51baf59fdc6?pvs=204). Source application commit: `e63a88f`.

| Term | Plain-language meaning |
| --- | --- |
| Flutter | Toolkit used to create the app |
| Dart | Programming language used in Flutter source files |
| Repository | A project folder with tracked change history |
| Git / GitHub | Git records changes; GitHub hosts the repository online |
| Commit | A named snapshot of tracked changes |
| PTA | Pure-tone audiometry: responding to tones at different frequencies |
| Frequency / Hz | How quickly a sound vibrates; related to pitch |
| FS | Existing frequency-selectivity battery comparing two masking conditions |
| Masking | Playing noise alongside a test sound for a defined purpose |
| DIN | Proposed spoken-digits-in-noise assessment |
| SNR / SRT | Speech/noise level relationship / a protocol-defined speech threshold |
| Calibration | Measuring and controlling what sound the device actually produces |
| Validation | Gathering evidence that a method works for its intended use |

Implemented in source: demo login, dashboard, Standard/FS workflows, local
profile/history and charts. Not established: working stimulus playback, reliable
microphone gate, calibrated dB HL, or clinical accuracy. Not implemented: real
authentication, DIN, SRT and combined PTA/DIN results.

The UI may say clinical report or confidence. Those labels alone are not evidence
of validated clinical performance. See [audit](../../project-audit.md) for details.
Return to [Project Home](../01-project-home.md).
