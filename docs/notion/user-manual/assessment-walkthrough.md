# Standard and FS assessment walkthrough

Last updated: 2026-11-05. Source version: 1.0.0+1. Notion status: published and read back.

[Open published Notion page](https://app.notion.com/p/40ff7c8ed9cf818288eed9dc50ffda7a?pvs=204). Source application commit: `e63a88f`.
This describes the existing source workflow, not a verified clinical procedure.

## Standard Audiometry

1. From Dashboard tap Standard Audiometry. Expected: ambient-noise screen.
2. The screen displays a microphone level and progresses when its value is <=45.
   The app has missing microphone setup and can progress without valid samples;
   do not treat this display as proof the room is suitable.
3. Intended next screen is Practice Mode. Play Sample Tone / Stop Sample controls
   the example. This checkout lacks WAV files, so playback is currently blocked.
4. After approved assets, permissions and calibration are separately verified,
   I'm Ready - Start Test starts the existing left-ear test. Yes/No buttons report
   whether the tone was heard. A dialog switches to the right ear.
5. Completion saves a local result and opens a score. View Clinical Report opens
   the audiogram/table. Exit returns to Dashboard.

## FS Test Battery

1. Tap FS Test Battery. It follows ambient check and practice, with sample tone
   and sample noise controls.
2. The first phase uses narrowband noise for left then right ear. A phase-complete
   dialog starts a second notched-noise phase, again left then right.
3. Completion opens an FS result. The report compares matching-frequency values
   between phases. This is the existing FS battery, not a spoken-digit test.

The score, confidence, dB labels and clinical wording are not verified clinical
findings. Do not raise device volume to work around absent sound. Research use
requires approved stimuli, safe calibrated output and validation. Developers
should follow [PTA details](../../pta-algorithm.md) and
[audio/calibration](../../audio-calibration.md). Back to [manual](../03-user-manual.md).
