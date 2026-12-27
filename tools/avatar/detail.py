"""Bake a repeatable, tileable skin microrelief map with Blender and NumPy."""

import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import body_detail
from lines import bake_lines
from muscle import definition, landmarks

N = 768
random = np.random.default_rng(855)
k = np.fft.fftfreq(N) * 2 * np.pi
frequency = k[:, None] ** 2 + k[None, :] ** 2


def blur(points, radius):
    return np.fft.ifft2(np.fft.fft2(points) * np.exp(-0.5 * radius**2 * frequency)).real


def field(radius):
    a = blur(random.normal(size=(N, N)), radius)
    return (a - a.mean()) / a.std()


def pits(count, radius):
    # A pore has a recessed centre and a very slightly raised margin.
    dots = np.zeros((N, N))
    y, x = random.integers(0, N, (2, count))
    dots[y, x] = random.random(count) ** 0.6
    return (blur(dots, radius * 2) - blur(dots, radius)) * radius**2 * 8.4


def save(name, values):
    h, w = values.shape[:2]
    image = bpy.data.images.new(name, w, h, alpha=False, float_buffer=False, is_data=True)
    pixels = np.dstack((values, np.ones((h, w))))
    image.pixels.foreach_set(np.clip(pixels, 0, 1).astype(np.float32).ravel())
    image.filepath_raw = str(Path(__file__).resolve().parents[2] / "player" / "skin" / (name + ".png"))
    image.file_format = "PNG"
    image.save()


def bake():
    small = pits(19600, 0.82)
    medium = pits(2900, 1.77)
    furrows = np.exp(-14 * field(5.5) ** 2)
    height = 0.57 + 0.095 * small + 0.22 * medium + 0.047 * field(1.05) + 0.056 * field(3.1)
    height += 0.048 * field(9.4) - 0.081 * furrows
    pigment = 0.51 + 0.081 * field(1.4) + 0.085 * field(5.4) + 0.109 * field(18) + 0.084 * field(55)
    grain = 0.5 + 0.13 * field(0.6) + 0.119 * field(2.4) + 0.066 * field(10)
    save("relief", np.stack((height, pigment, grain), 2))


def bake_muscles():
    # UV2.x mirrors either side, V covers the shin through the neck.
    w, h = 448, 1200
    x = (np.arange(w) + 0.5)[None, :] * 0.35 / w
    z = ((np.arange(h) + 0.5) * 1.5 / h + 0.1)[:, None]
    front, back = definition(x, z)
    clavicle, spine = landmarks(x, z)
    relief = np.stack((front / 20 + 0.5, back / 20 + 0.5, (clavicle + spine) / 12 + 0.5), 2)
    save("anatomy", relief)


def fibers():
    """Bake a small groom atlas. Channels are strand value, sheen and coverage."""
    h, w = 1024, 192
    atlas = np.zeros((h, w * 4, 3))
    rng = np.random.default_rng(42)
    rows = np.arange(h)[:, None]
    t = rows / h
    for strip, count in enumerate([8, 24, 53, 77]):
        pixels = atlas[:, strip * w : (strip + 1) * w]
        for _ in range(count):
            u, phase, speed, slope, gloss, light, taper = rng.random(7)
            wave = 6.28 * phase + (5 + speed * 8) * t
            centre = w * (0.105 + 0.79 * u + 0.124 * (slope - 0.5) * t)
            centre += (3.4 + 5.1 * speed) * np.sin(wave) + 2.35 * np.cos(2.17 * wave + u * 5)
            centre += 1.15 * np.cos(22 * t + 18 * u)
            width = 6 if strip == 0 else 3.8 if strip == 1 else 2.45
            width *= rng.uniform(0.72, 1.42)
            # Vary roots and ends separately. Fade at the very edge of each strip.
            start = rng.uniform(-0.17, 0.085)
            end = 1.0 - 0.216 * (1.0 - taper) ** 2
            radius = width * np.clip((t - start) * 20, 0.0, 1.0) * np.clip((end - t) * 9, 0.0, 1.0)
            columns = np.floor(centre).astype(int) + np.arange(-12, 13)[None, :]
            columns = columns.clip(0, w - 1)
            distance = (columns - centre) / np.maximum(0.001, radius)
            mask = np.clip((1 - np.abs(distance)) * 3 + 0.5, 0, 1)
            mask *= (radius > 0) * np.clip(np.minimum(columns, w - 1 - columns) / 12, 0, 1)
            density = 0.22 + 0.48 * light + 0.16 * np.cos(distance * 1.6) + 0.06 * np.cos(2 * wave)
            spec = 0.19 + 0.59 * gloss + 0.15 * np.sin(1.6 * wave) + 0.045 * rng.normal(size=t.shape)
            old = pixels[rows, columns]
            pixels[rows, columns, 0] = density * mask + old[:, :, 0] * (1 - mask)
            pixels[rows, columns, 1] = spec * mask + old[:, :, 1] * (1 - mask)
            pixels[rows, columns, 2] = np.maximum(old[:, :, 2], mask)
    save("fibers", atlas[::-1])


if __name__ == "__main__":
    bake()
    bake_muscles()
    save("body_detail", body_detail.bake())
    save("lines", bake_lines())
    fibers()
