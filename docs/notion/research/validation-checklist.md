# Planned validation and calibration

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf814296b9fb557081a91e?pvs=204). Source application commit: `e63a88f`.
The following are future steps, not completed measurements.

1. Agree the research protocol, units, safety limits and success criteria with
   the supervisor. Write down which methods are approved.
2. Recover approved audio and fix microphone/valid-reading and playback lifecycle
   problems. Check permission refusal and missing-sound errors explicitly.
3. Fix the phone/headphone/volume configuration and measure actual outputs using
   appropriate equipment and supervision. Check left/right routing and masking.
4. Record versioned calibration and stimulus/configuration information. Current
   result records do not contain those fields, so future code/migration is required.
5. Test algorithms with known examples; then test hardware output; then conduct
   approved usability/research comparisons. These answer different questions.
6. Record what was measured, date, equipment, conditions and uncertainty. Keep
   identifiable source records private. Report incomplete checks honestly.

A debug APK build means the software packaged successfully. Widget tests mean
selected software interactions matched expectations. Neither means calibrated
hearing thresholds. See [technical validation](../../validation.md) and
[calibration procedure](../../audio-calibration.md). Back to [Research](../05-research-and-validation.md).
