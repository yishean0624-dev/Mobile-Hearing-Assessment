# Audio and calibration

Updated 2026-11-05; app 1.0.0+1. **No calibration measurements or clinical
validation evidence were supplied or produced.** The APK build and widget tests
do not verify acoustic output. See [PTA](pta-algorithm.md) for actual parameters.

## Implemented audio requests

The PTA screen owns separate tone and mask AudioPlayers, both configured to loop.
It requests balance -1 for left and +1 for right, with mode-dependent masks.
Practice uses balance 0. Playback is stopped on response/explicit exit and players
are disposed, but outstanding delayed callbacks are not cancelled. Separate
players do not establish sample-synchronized stereo rendering.

`AssetSource` requests these relative names:

| Family | Frequencies / use | Checkout status |
| --- | --- | --- |
| tone_<Hz>.wav | Standard pool, 250 through 8000 Hz | Missing |
| pulsed_tone_<Hz>.wav | FS pool, 500 through 8000 Hz | Missing |
| noise_<Hz>_nb.wav | Narrowband masks, both modes | Missing |
| noise_<Hz>_p70.wav | FS notched phase | Missing |

There is no assets directory or active pubspec asset declaration. Waveform
generation, sample rates, bit depth, spectra, ramps, notch definition, channel
content, loudness normalization, and licensing cannot be inferred from filenames.
No stimulus generator is implemented. Recover approved originals before bundling;
record provenance and checksums. Default asset-prefix behavior is described by the
[audioplayers package](https://pub.dev/packages/audioplayers); confirm exact paths
against the locked version rather than renaming scientific stimuli casually.

## Legacy offsets and acoustic assumptions

Completion adds fixed normalized offsets, then displays values times 100 as dB HL.
The values and fallback are listed in [PTA](pta-algorithm.md). No profile identifier,
transducer serial, reference measurement, device model, system volume, or audio
route is saved. These constants have no supplied measured basis. They do not
establish reference equivalent threshold SPL or clinical HL calibration.

The ambient service reports noise_meter meanDecibel with a 45 threshold. There is
no frequency-weighted ambient acceptance protocol or microphone calibration in
the repository. The [plugin's documentation](https://pub.dev/packages/noise_meter)
describes microphone integration; it does not validate this app's quiet gate.

## Planned measurement procedure — not completed

1. Obtain the approved protocol and appropriate reference equipment/coupler with
   a qualified supervisor. Define units, tolerances, limits, and acceptance criteria
   before measurements. Do not invent regulatory or clinical claims.
2. Fix and record phone/OS, headset/transducer, connector or adapter, audio route,
   system volume, sample format, processing/enhancement settings, and stimulus hashes.
3. Measure each channel/frequency/level across the intended operating range.
   Check clipping, distortion, noise spectrum, ramps, routing, leakage and repeatability.
4. For antiphasic DIN, verify polarity/phase relationship and shared timing at the
   output; balance controls and independent players alone are insufficient evidence.
5. Store a reviewed versioned calibration profile with units, mappings, device
   restrictions, measurement date/equipment/procedure, uncertainty, approval and
   acceptance results. Keep raw confidential research records outside Git/Notion.
6. Record the profile ID, algorithm/stimulus versions, output configuration, and
   relevant test settings with every future session. Define behavior when hardware
   or route changes invalidate the profile.

These are proposed requirements, not implemented profile files, schema fields,
measured corrections, or completed findings. Existing records lack the metadata
needed to reconstruct acoustic conditions. See [data](data-dictionary.md) and
[validation](validation.md).
