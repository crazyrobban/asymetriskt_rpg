"""Bake tileable surface data for armory.gdshader. Requires NumPy."""

from pathlib import Path
import struct
import zlib

import numpy as np


def wear(size=1024):
    """One tile spans 340 mm. RG slopes, B oxide and A cuts with raised lips."""
    rng = np.random.default_rng(16)
    y = np.fft.fftfreq(size)[:, None]
    x = np.fft.rfftfreq(size)

    def noise(radius, height=None):
        # Filtering in frequency space makes every scale periodic on both axes.
        spectrum = np.fft.rfft2(rng.standard_normal((size, size)))
        kernel = np.exp(-18 * ((radius * x)**2 + ((height or radius) * y)**2))
        field = np.fft.irfft2(spectrum * kernel)
        return field / field.std()

    hammer = noise(21)
    grain = noise(0.6)
    blush = 0.55*noise(63) + 0.25*hammer + 0.35*noise(8) + 0.24*noise(2.4)
    oxide = 0.5 + 0.25*blush + 0.079*grain
    metal = 2.8*hammer + 0.62*noise(7) + 0.12*noise(2.25) + 0.023*grain
    metal += 0.054*noise(0.65, 12.0)
    cuts = np.zeros_like(oxide)

    # A glancing scrape leaves several fine, uneven, nearly parallel tracks.
    # Vary curvature and spacing and taper both ends before wrapping the tile.
    for _ in range(310):
        ox, oy = rng.uniform(0, size, 2)
        theta = rng.uniform(-np.pi, np.pi)
        stride = rng.lognormal(3.0, 0.68)
        for _ in range(rng.integers(1, 5)):
            length = min(177, 6 + stride * rng.uniform(.35, 1.65))
            width = rng.uniform(0.51, 1.65)
            angle = theta + rng.normal(0, 0.043)
            a, b = np.cos(angle), np.sin(angle)
            radius = round(length + 4)
            cx, cy = np.rint([ox, oy] + rng.normal(0, 7, 2)).astype(int)
            i = np.arange(-radius, radius+1)
            u = (a*i + b*i[:, None])/length
            v = (a*i[:, None] - b*i + rng.normal(0, 2.5)*u**2)/width
            fade = np.maximum(0, 1-u**2)**1.4
            px = np.ix_((cy+i) % size, (cx+i) % size)
            depth = rng.uniform(.35, 1) * fade * np.maximum(.05, 1 + .26*grain[px])
            lip = .76*np.exp(-2*(v-.98)**2)
            gouge = np.exp(-2*v**2)
            cuts[px] += depth*(lip - gouge)
            metal[px] += depth*(.12*lip - .72*gouge)
    # Pitting gathers under the oxidation. Central differences cross tile seams.
    pits = np.clip((oxide-.59) * 2.3, 0, 1) * np.maximum(0, noise(.84)-.98)
    metal -= .39*pits

    def slope(axis):
        return .5 + .72*(np.roll(metal, -1, axis) - np.roll(metal, 1, axis))

    data = np.stack((slope(1), slope(0), oxide, .5 + .57*cuts - .26*pits), axis=-1)
    return (np.clip(data, 0, 1)*255+.5).astype(np.uint8)


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag+data))


if __name__ == "__main__":
    path = Path(__file__).resolve().parents[2] / "player/armor/patina.png"
    pixels = wear()
    header = struct.pack(">2I5B", pixels.shape[1], pixels.shape[0], 8, 6, 0, 0, 0)
    data = zlib.compress(b"".join(b"\0"+row.tobytes() for row in pixels), 9)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", data) + chunk(b"IEND", b""))
