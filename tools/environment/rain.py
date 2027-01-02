"""Bake the rain loop. Run with Python 3, NumPy and FFmpeg from the project root."""
from pathlib import Path
import subprocess

import numpy as np


RATE = 32000
COUNT = RATE * 14
rng = np.random.default_rng(74681)
t = np.arange(COUNT) / RATE
f = np.fft.rfftfreq(COUNT, 1 / RATE)


def band(lo, hi):
    # Filter a circular buffer so every layer wraps without a crossfade.
    source = np.fft.rfft(rng.normal(size=COUNT))
    source *= (1 - np.exp(-(f / lo)**2)) / (1 + (f / hi)**2)
    return np.fft.irfft(source)


def shower():
    bed = band(85, 440) * 0.6 + band(600, 2600) * 0.3 + band(4500, 9000) * 0.06
    return bed / bed.std()


# A broad wash in the distance. Nearer drops strike leaves and stone at
# different rates. Each impact has its own decay, pan and splash.
gusts = 0.93 + 0.09 * np.sin(t * np.pi * 3 / 7) + 0.045 * np.sin(t * np.pi * 8 / 7)
stereo = np.column_stack((shower(), shower())) * 0.65 + shower()[:, None] * 0.76
for i in range(2500):
    length = rng.integers(210, 1350)
    x = np.arange(length) / RATE
    pitch = rng.uniform(650, 4350)
    decay = np.exp(-x * (RATE * 5 / length)) * (1 - np.exp(-x * 7500))
    tap = np.sin(2 * np.pi * pitch * x * (1 + 8 * x))
    spray = np.convolve(rng.normal(size=length), (0.25, 0.5, 0.25), mode="same")
    drop = (spray + 0.48 * tap) * decay * rng.uniform(0.5, 5.5)
    pan = rng.uniform(0.08, 0.92)
    at = (rng.integers(COUNT) + np.arange(length)) % COUNT
    stereo[at] += drop[:, None] * np.sqrt([pan, 1 - pan])
stereo *= gusts[:, None]
stereo *= 0.85 / np.abs(stereo).max()
# Keep synthesized reference audio separate from the recorded game loops.
target = Path("build/rain-prototype.ogg")
target.parent.mkdir(exist_ok=True)
subprocess.run(["ffmpeg", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE),
                "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", "-fflags",
                "+bitexact", "-y", str(target)], input=stereo.astype("<f4").tobytes(), check=True)
