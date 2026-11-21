"""Generate uncalibrated, periodic one-third-octave masking noise.

Reference for bandwidth choice: BSA Pure Tone Audiometry (2018), section 8.3:
https://www.thebsa.org.uk/wp-content/uploads/2024/01/Recommended-Procedure-Pure-Tone-Audiometry-2018.pdf
This is a research stimulus, not a certified audiometer noise source. Acoustic
level, effective masking level, routing and headphone response need measurement.
No changes are made to the app's legacy masking decisions or playback volume.

Uses only Python's standard library. Independent seeded Gaussian Fourier bins
are restricted to fc * 2**(+/-1/6); an inverse FFT produces a periodic waveform.
The full period loops without an inserted fade or silent gap (the audio player
may still introduce a gap). Peak normalization is -12 dBFS, NOT SPL, HL or EML.
"""
import argparse
import array
import cmath
import hashlib
import json
import math
from pathlib import Path
import random
import sys
import wave

FREQUENCIES = (250, 500, 1000, 1500, 2000, 3000, 4000, 6000, 8000)
SAMPLE_RATE = 48000
DURATION_SECONDS = 3
FRAMES = SAMPLE_RATE * DURATION_SECONDS
PEAK = 10 ** (-12 / 20)


def fft(values, inverse=False):
    """In-place mixed-radix FFT; inverse normalization preserves amplitude.

    Three seconds at 48 kHz is 144000 samples (factors 2, 3 and 5).
    Use radix 3/5 decomposition before the existing radix-two fast path so the
    generated noise remains exactly periodic rather than truncating a period.
    """
    n = len(values)
    if n == 0:
        raise ValueError('FFT requires at least one sample')
    if n & (n - 1):
        radix = next((factor for factor in (3, 5) if n % factor == 0), None)
        if radix is None:
            raise ValueError('FFT length must contain only factors 2, 3 and 5')
        parts = [values[offset::radix] for offset in range(radix)]
        for part in parts:
            fft(part, inverse=inverse)
        sign = 2j if inverse else -2j
        for k in range(n):
            step = cmath.exp(sign * math.pi * k / n)
            phase = 1 + 0j
            value = 0j
            for part in parts:
                value += part[k % (n // radix)] * phase
                phase *= step
            values[k] = value / radix if inverse else value
        return
    j = 0
    for i in range(1, n):
        bit = n >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j ^= bit
        if i < j:
            values[i], values[j] = values[j], values[i]
    size = 2
    while size <= n:
        half = size // 2
        step = cmath.exp((2j if inverse else -2j) * math.pi / size)
        for start in range(0, n, size):
            phase = 1 + 0j
            for i in range(start, start + half):
                a, b = values[i], values[i + half] * phase
                values[i], values[i + half] = a + b, a - b
                phase *= step
        size *= 2
    if inverse:
        for i in range(n):
            values[i] /= n


def samples_for(frequency):
    rng = random.Random(20261121 + frequency)
    spectrum = [0j] * FRAMES
    lower = frequency * 2 ** (-1 / 6)
    upper = frequency * 2 ** (1 / 6)
    for k in range(math.ceil(lower * FRAMES / SAMPLE_RATE),
                   math.floor(upper * FRAMES / SAMPLE_RATE) + 1):
        value = complex(rng.gauss(0, 1), rng.gauss(0, 1))
        spectrum[k] = value
        spectrum[-k] = value.conjugate()
    fft(spectrum, inverse=True)
    scale = 32767 * PEAK / max(abs(value.real) for value in spectrum)
    return array.array('h', (round(value.real * scale) for value in spectrum))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--replace', action='store_true')
    options = parser.parse_args()
    folder = (Path(__file__).resolve().parents[2] / 'assets' / 'audio' /
              'standard_audiometry' / 'masking')
    targets = [folder / f'noise_{f}_nb.wav' for f in FREQUENCIES]
    if not options.replace and any(path.exists() for path in targets):
        raise SystemExit('Masking files already exist; use --replace explicitly.')
    folder.mkdir(parents=True, exist_ok=True)
    records = []
    for frequency, path in zip(FREQUENCIES, targets):
        samples = samples_for(frequency)
        rms = math.sqrt(sum(v * v for v in samples) / len(samples)) / 32767
        if sys.byteorder != 'little':
            samples.byteswap()
        with wave.open(str(path), 'wb') as output:
            output.setparams((1, 2, SAMPLE_RATE, 0, 'NONE', 'not compressed'))
            output.writeframes(samples.tobytes())
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        records.append(dict(file=path.name, center_hz=frequency,
                            lower_hz=frequency * 2 ** (-1 / 6),
                            upper_hz=frequency * 2 ** (1 / 6),
                            rms_dbfs=20 * math.log10(rms), sha256=digest))
        print(f'{path.name}: {digest}')
    (folder / 'manifest.json').write_text(json.dumps(dict(
        status='uncalibrated research stimuli', sample_rate=SAMPLE_RATE,
        frames=FRAMES, duration_seconds=DURATION_SECONDS,
        channels=1, pcm_bits=16, peak_dbfs=-12,
        bandwidth_octaves=1 / 3, seed_base=20261121,
        generation='Gaussian Fourier bins; periodic mixed-radix inverse FFT', files=records),
        indent=2) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main()
