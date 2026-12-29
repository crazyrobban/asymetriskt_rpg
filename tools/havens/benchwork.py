"""Small crafts on the two laneside benches. Every working tip has a local origin."""
from math import pi
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, LINEN, WOOL, LEATHER, BRASS, METAL, ROPE,
                  rx, ry, rz, xyz, tint, bezier)
from craft import (GOLD, BRONZE, IRON, OAK, WALNUT, DARK, PINE, HORN, rivet, strip)

BERRY, CREAM, MOSS, LEAD = '902540', 'efe3bf', '315b46', '62657a'


def sampler(m):
    # Taut fabric on a hoop with the sunwheel of Highhaven in progress.
    strip(m, (0, 0, 0), 148, 8, CREAM, LINEN, 40)
    for h in (-7, 7):
        m.ring((0, h, 0), 148, 7, PINE, WOOD, 45, 6)
        m.ring((0, h-2, 0), 151, 3, WALNUT, WOOD, 45, 5)
    for k in range(13):
        with m.at(basis=ry(360*k/13)):
            for s in SIDES:
                m.tube(bezier([(0, 6, 27), (s*19, 7, 65), (s*24, 6, 109),
                               (0, 6, 121)], 9), 3.2, BERRY, WOOL, 5)
                m.oval((s*6, 6, 82), (6, 2, 30), 'bd5652', WOOL, 6, 4)
            m.oval((0, 7, 19), (7, 3, 10), 'd7963f', WOOL, 7, 4)
    for radius in (32, 127, 134):
        m.ring((0, 5, 0), radius, 2, MOSS, WOOL, 45, 4)
    with m.at((-147, 0, 0)):
        m.box((0, 0, 0), (23, 24, 64), WALNUT, WOOD, 5)
        for z in SIDES:
            rivet(m, (0, 14, z*23), 6, BRONZE, Y)
    # A corner left outside the frame, folded along the lap.
    u = np.linspace(-1, 1, 32)
    t = np.linspace(0, 1, 19)[:, None]
    d = 146-89*t
    x = d*np.sin(u*1.04)+67*u*t
    y = -184*t+5*np.sin(11*u-2*t)
    z = -146*np.cos(u*1.04)-62*np.sin(t*pi*.63)-19*np.sin(u*7-1.6*t)
    piece = xyz(x, y, z)
    m.grid(piece, CREAM, LINEN)
    m.grid(piece[-3:-1]-Z*1.4, BERRY, WOOL)
    m.tube(piece[-1], 3, HORN, WOOL)


def needle(m):
    m.lathe([(-58, 0), (-22, 1.8), (51, 2), (60, 1)], 'cfd2cd', METAL, 9)
    m.ring((0, 63, 0), (3, 1, 7), 1.8, BRONZE, BRASS, 12, 4, rx(90))


def yarn(m):
    # Work basket, spools and a pair of steel shears.
    m.lathe([(1, 0), (5, 97), (24, 113), (112, 149), (119, 142),
             (39, 101), (37, 0)], OAK, WOOD, 26)
    for i in range(10):
        m.ring((0, 18+11*i, 0), 116+i*3.86, 6, PINE if i%2 else OAK, ROPE, 26, 5)
    for i in range(17):
        with m.at(basis=ry(i*360/17)):
            m.bar((0, 11, 115), (0, 121, 152), (9, 7), PINE, WOOD, 2)
    for j, dye in enumerate((BERRY, HORN, MOSS, LEAD)):
        with m.at(basis=ry(90*j)):
            m.oval((0, 99, 79), (53, 56, 61), dye, WOOL, 11, 6)
            for k in range(5):
                m.ring((0, 101, 79), (56, 1, 59), 4, dye, WOOL, 13, 5, rx(69)@rz(19*k))
    for sign in SIDES:
        with m.at((0, 157, 0), rz(18*sign)):
            m.box((0, 0, 0), (6, 168, 9), IRON, METAL, 1)
            m.ring((0, 101, 0), 22, 5, BRONZE, BRASS, 13, 6, rx(90))


def boot(m):
    # Upside-down boot on its last. The near row of nails faces the worker.
    m.box((0, -89, 0), (257, 114, 132), '733d2b', LEATHER, 36)
    m.oval((108, -71, 0), (75, 58, 69), WALNUT, LEATHER, 16, 8)
    m.box((-61, -124, 0), (142, 131, 135), WALNUT, LEATHER, 34)
    for h in (-194, -175, -146):
        m.ring((-63, h, 0), (75, 1, 68), 7, DARK, LEATHER, 16)
    m.box((8, -24, 0), (315, 34, 157), DARK, LEATHER, 15)
    m.box((-93, -10, 0), (111, 32, 148), '3f2824', LEATHER, 15)
    m.oval((88, -16, 0), (99, 17, 81), '724e34', LEATHER, 21, 6)
    for z in SIDES:
        for i in range(9):
            x = i*31-119
            rivet(m, (x, 7 if i<3 else -4, z*60), 4.7, BRONZE, Y)
        m.box((0, -109, z*61), (105, 31, 16), DARK, LEATHER, 5)
        m.box((-21, -109, z*70), (33, 39, 6), BRONZE, BRASS, 3)
    for x in (23, 59, 91):
        rivet(m, (x, 1, 29), 5, IRON, Y)
