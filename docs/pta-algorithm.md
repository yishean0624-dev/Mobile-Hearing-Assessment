# Existing PTA, masking, and FS algorithms

Updated 2026-11-05; app 1.0.0+1. Source:
`lib/features/pta/presentation/unified_audiometry_screen.dart` and
`lib/features/pta/domain/`. This records actual code, including comment mismatches.
The structural refactor preserves these decisions.

## Units and initialization

`vol` is an audioplayers normalized control in [0,1]. The code presents
`value * 100` as dB and uses dB HL headings. No measured mapping to sound pressure
level (SPL) or hearing level (HL) was supplied. A .10 volume change or constant
offset does not establish a 10 dB acoustic change.

Standard pool, Hz: 250, 500, 1000, 1500, 2000, 3000, 4000, 6000, 8000.
FS omits 250. Both begin at 1000 Hz left. Standard starts at .4; FS narrowband
at .8, FS notched at .65. Once current-ear/phase results exist, the last measured
threshold becomes the next starting volume. GP does not predict this amplitude.

Practice requests a central-balance 1000 Hz tone at .5. FS uses pulsed tone and
offers narrowband sample noise at .8. Actual tone/mask players loop until stopped.
New frequencies delay 500 ms. Response replay delays are random integers from
1000 through 2499 ms. Seed and actual timings are not saved.

## Actual threshold transitions

Updates are rounded to two decimals and clamped to [0,1]. Each frequency resets
`hasReversed=false` and `thresholdConfirmations=0`.

| Response / condition | Actual update |
| --- | --- |
| Yes, vol <=.01 | Record current volume immediately |
| Other Yes | Subtract .10; set hasReversed=true; schedule playback |
| No, vol >=1 | Record current volume; no distinct no-response flag |
| No after hasReversed | Add .05; increment confirmations; record increased volume at count >=2, else replay |
| Other No | Add .05 and replay |

The count increments on **misses**, does not track hits at one candidate level,
and is not reset by an intervening Yes. The clinical two-out-of-three ascending
response comment therefore does not describe the implementation. Example: .4
Yes → .30; No → .35/count 1; No → .40/count 2, recording .40 without replaying it.
This is a code walkthrough, not a clinical recommendation.

No maximum trial count, catch trials, response reliability calculation, or distinct
no-response outcome exists. Replay callbacks are uncancelled and response buttons
are not disabled between presentations; see [audit](project-audit.md).

## Frequency selection and stopping

GP kernel: `exp(-(f1-f2)^2/(2*1000^2))` over linear Hz. It builds covariance K,
adds .01 to the diagonal, and calculates `1-k.transpose*inverse(K+.01I)*k`.
No tested points gives uncertainty 1. Matrix inversion has no pivoting.

Tested candidates are removed; the highest uncertainty wins. Strict greater-than
retains the first candidate on an exact tie. Confidence is `1-maxUncertainty`,
or 1 when no candidates remain. An ear stops when the pool is empty, or confidence
>=.95 after at least four points. GP never uses measured threshold amplitudes or
imputes untested thresholds. Confidence is an internal heuristic.

Left completion stores the mean raw threshold for standard masking. Right starts
at 1000 Hz; tested lists are cleared but results remain. After FS baseline, copies
of both maps are retained; current maps/lists clear and left/right repeat in notch phase.

## Masking and requested routing

| Mode | Tone | Mask |
| --- | --- | --- |
| Standard left | balance -1, `tone_<Hz>.wav`, vol | None |
| Standard right | balance +1, continuous | If vol minus mean raw left threshold >.4: `noise_<Hz>_nb.wav`, volume 1, balance -1 |
| FS baseline | balance -1/+1, `pulsed_tone_<Hz>.wav` | Always same ear, `noise_<Hz>_nb.wav`, volume 1 |
| FS notch | same pulsed tone/routing | Always same ear, `noise_<Hz>_p70.wav`, volume 1 |

These are software requests. Physical separation, channels, spectra, phase,
crossover and synchronization are unverified. No masking plateau or frequency-
specific interaural attenuation model exists. FS is distinct from DIN.

## Offsets, persistence, score

Completion adds legacy frequency-specific normalized offsets and clamps to [0,1].
FS offsets both notch and retained baseline maps.

| Hz | 250 | 500 | 1000 | 1500 | 2000 | 3000 | 4000 | 6000 | 8000 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Offset | .10 | .12 | .15 | .15 | .12 | .14 | .16 | .18 | .20 |

Fallback .15. These are unverified constants, not a measured profile. Raw pre-offset
values are not separately saved. Each ear's PTA is `truncate(mean(values*100))`
across all measured final-phase frequencies. Worse ear = max(ptaLeft,ptaRight);
score = max(0,100-worse); Good Hearing if worse <=25, else Hearing Loss. This is
not a specified fixed-frequency clinical PTA. FS also saves this score based on
notched thresholds, though its UI emphasizes FS differences.

The result stores a local display date and [result maps](data-dictionary.md).
FS report computes rounded narrowband*100 minus rounded notch*100, then rounds
the difference to a multiple of five. Both phase values must exist at a frequency.
Lines joining available audiogram points do not represent extra measurements.

## Methodology still to agree

No separate approved FYP protocol was supplied beyond future DIN requirements.
Do not invent one. Scientific changes must separately specify confirmation rules,
true acoustic levels/limits, PTA summary frequencies, no-response coding, masking,
stopping, and confidence interpretation. Record protocol versions, rationale,
unit/regression tests and measurement evidence. See [validation](validation.md).
