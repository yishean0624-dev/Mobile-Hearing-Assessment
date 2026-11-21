"""Generate the uncalibrated pure-tone pack used by the lab workflow.

PCM mono avoids embedding left/right routing; the app selects the earphone.
Three-second files have 20 ms raised-cosine ramps and play once per request.
Digital peak is -12 dBFS, not an acoustic SPL or HL level. Measure this exact
pack through the intended device and headphones before interpreting levels.
Existing files require an explicit --replace option to overwrite.
"""
import array
import argparse
import hashlib
import math
from pathlib import Path
import sys
import wave

FREQUENCIES = (250, 500, 1000, 1500, 2000, 3000, 4000, 6000, 8000)
SAMPLE_RATE = 48000
FRAMES = SAMPLE_RATE * 3
RAMP = 960
PEAK = 10 ** (-12 / 20)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--replace', action='store_true')
    options = parser.parse_args()
    assets = (Path(__file__).resolve().parents[2] / 'assets' / 'audio' /
              'standard_audiometry' / 'frequency')
    assets.mkdir(parents=True, exist_ok=True)
    targets = [assets / f'tone_{frequency}.wav' for frequency in FREQUENCIES]
    if not options.replace and any(path.exists() for path in targets):
        raise SystemExit('Tone files already exist; refusing to overwrite a measured pack.')
    for frequency, path in zip(FREQUENCIES, targets):
        samples = array.array('h')
        for i in range(FRAMES):
            distance = min(i, FRAMES - 1 - i)
            envelope = (0.5 - 0.5 * math.cos(math.pi * distance / RAMP)
                        if distance < RAMP else 1.0)
            samples.append(round(32767 * PEAK * envelope *
                                 math.sin(2 * math.pi * frequency * i / SAMPLE_RATE)))
        if sys.byteorder != 'little':
            samples.byteswap()
        with wave.open(str(path), 'wb') as output:
            output.setparams((1, 2, SAMPLE_RATE, 0, 'NONE', 'not compressed'))
            output.writeframes(samples.tobytes())
        print(f'{path.name}: {hashlib.sha256(path.read_bytes()).hexdigest()}')


if __name__ == '__main__':
    main()
