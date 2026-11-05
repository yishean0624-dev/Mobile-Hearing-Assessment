# Current algorithms and research limits

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf81a9b5bbe06aa445cdb2?pvs=204). Source application commit: `e63a88f`.

Standard PTA changes a normalized playback-volume control after Yes/No responses.
GP chooses which frequency to measure next using uncertainty, not measured
threshold prediction. The displayed confidence is a heuristic.

The code's threshold confirmation counts misses after a reversal, despite comments
describing a clinical ascending-response rule. Adding constant offsets and showing
volume times 100 does not establish dB HL. Exact transitions are documented in
[PTA](../../pta-algorithm.md); this refactor leaves them unchanged.

FS compares narrowband and notched-noise phases. DIN would ask users to recognize
spoken digits in noise and calculate a protocol-defined SRT. English antiphasic
DIN and combined PTA/DIN are planned, not implemented. Numerical trial counts,
SNR changes and SRT calculation rules still need an approved protocol.

Do not place participant names, consent forms or confidential findings in this
manual. Use approved private research storage. Back to [Research](../05-research-and-validation.md).
