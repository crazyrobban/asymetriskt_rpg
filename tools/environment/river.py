"""Bake an original, seamless brook ambience with NumPy and FFmpeg."""

from pathlib import Path
import subprocess

import numpy as np


RATE = 32000
COUNT = RATE * 17
rng = np.random.default_rng(195)
t = np.arange(COUNT) / RATE
f = np.fft.rfftfreq(COUNT, 1 / RATE)


def wash(low, high):
    bins = np.fft.rfft(rng.normal(size=COUNT))
    bins *= (1 - np.exp(-(f / low)**3)) / (1 + (f / high)**3)
    samples = np.fft.irfft(bins)
    return samples / samples.std()


# A broad bed of moving water, with shorter streams hitting the stones
# to either side. Modulate each band independently to avoid a fixed hiss.
bed = wash(66, 360) * 0.47 + wash(340, 1400) * 0.23
stereo = np.zeros((COUNT, 2))
for channel in range(2):
    flutter = 0.85 + 0.16 * np.tanh(wash(0.33, 3.5))
    stereo[:, channel] = bed + flutter * (wash(145, 690) * 0.4 + wash(890, 3600) * 0.18)
    stereo[:, channel] += wash(1500, 6200) * (0.09 + 0.034 * np.tanh(wash(0.2, 1.4)))

# Air pockets release in short groups. The smaller the remaining bubble,
# the higher its resonance. Wrap tails across the seam of the loop.
for _ in range(740):
    start = rng.integers(COUNT)
    pan = rng.uniform(0.08, 0.92)
    for _ in range(rng.integers(2, 11)):
        duration = rng.uniform(0.012, 0.084)
        x = np.arange(round(duration * RATE)) / RATE
        life = x / duration
        pitch = np.exp(rng.uniform(np.log(215), np.log(2820)))
        pulse = np.sin(np.pi * 2 * pitch * x * (1 + life * rng.uniform(0.05, 0.42)))
        splash = np.convolve(rng.normal(size=len(x)), [0.2, 0.4, 0.3, 0.1], mode="same")
        envelope = (1 - np.exp(-x * 1300)) * np.exp(-5.3 * life) * rng.uniform(0.09, 1.06)
        at = (start + np.arange(len(x))) % COUNT
        stereo[at] += ((0.79 * pulse + splash) * envelope)[:, None] * np.sqrt([pan, 1 - pan])
        start += rng.integers(35, 2050)
stereo *= 0.96 + 0.09 * np.sin(t * np.pi * 6 / 17)[:, None]
stereo *= 0.72 / np.abs(stereo).max()
# Keep synthesized reference audio separate from the recorded game loops.
target = Path("build/river-prototype.ogg")
target.parent.mkdir(exist_ok=True)
subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE),
                "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", "-fflags",
                "+bitexact", "-y", str(target)], input=stereo.astype("<f4").tobytes(), check=True)
