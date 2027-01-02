"""Shared fittings for the Amber Hart. Millimetres, Y up, detail faces positive Z."""
from math import sin, cos, pi, tau
import numpy as np
from mesh import (X, Y, Z, O, BRASS, METAL, WOOD, PAINT, ROPE, LAMP, EARTH, LEAF,
                  SIDES, rx, ry, rz, orient, bezier, xyz, tint)

# Keep these in step with finish.gdshaderinc. Codes below 23 are shared with the market.
STONE, PLASTER, GLASS, FOAM, ALE, WAX, EMBER, RUG, SLATE, ENAMEL, SILK, SKIN = range(23, 35)
GOLD, BRONZE, COPPER = 'efb458', 'ad7033', 'c46531'
IRON, STEEL, SOOT = '38343a', '9c9391', '241d20'
OAK, WALNUT, DARK, PINE, MAHOGANY = '915331', '63321e', '40211a', 'b27139', '732e21'
GREEN, WINE, BLUE = '125043', '852235', '19374b'
IVORY, LINEN, HORN, WHEAT = 'fff4cc', 'dac199', 'e6cb99', 'eab44e'


def rivet(m, p, radius=8, dye=GOLD, axis=Z):
    m.oval(p, (radius, radius*.54, radius), dye, BRASS, 8, 4, orient(axis))


def strip(m, p, r, h, color=BRONZE, material=BRASS, n=20, taper=0):
    with m.at(p):
        m.lathe([(-h/2, r), (h/2, r+taper)], color, material, n)


def medallion(m, p, radius, dye=GREEN):
    with m.at(p, rx(90)):
        m.lathe([(-12, 0), (-12, radius), (6, radius), (11, radius*.97), (11, 0)],
                dye, PAINT, 28)
        for frac in (.86, 1.):
            m.ring((0, 10, 0), radius*frac, max(2, radius*.025), GOLD, BRASS, 32)
        for i in range(12):
            with m.at(basis=ry(i*30)):
                rivet(m, (0, 10, radius*.93), .036*radius, GOLD, Y)


def hart(m, origin, scale=1., color=GOLD):
    """Relief of a hart and its branching antlers. Repeated on the sign and casks."""
    with m.at(origin, np.eye(3)*scale):
        m.oval((0, -19, 0), (25, 40, 16), color, BRASS, 14)
        m.oval((0, -45, 5), (15, 23, 17), color, BRASS)
        m.oval((0, -61, 16), (11, 7, 7), DARK, METAL)
        for side in SIDES:
            with m.at(basis=np.diag([side, 1, 1])):
                m.oval((32, -4, 1), (10, 25, 6), color, BRASS, 10, 5, rz(-61))
                m.oval((32, -5, 6), (4, 16, 2), BRONZE, BRASS, 8, 4, rz(-61))
                m.oval((14, -21, 14), (3.4, 5.2, 2), SOOT, METAL, 8, 4, rz(-40))
                m.tube(bezier([(10, 1, 1), (34, 26, 4), (86, 31, 0), (79, 78, 0)]),
                       np.linspace(6, .3, 11), color, BRASS)
                for x, y, reach in [(24, 12, 37), (47, 24, 44), (66, 39, 38), (76, 51, 24)]:
                    m.tube(bezier([(x, y, 0), (x-8, y+10, 0), (x-4, y+reach, 0)], 6),
                           np.linspace(3.9, .3, 7), color, BRASS, 5)


def cask(m, scale=1., tap=False):
    """Coopered barrel. Rotate onto its side to use the tapped end."""
    with m.at(basis=np.eye(3)*scale):
        rings = [(0, 291), (54, 305), (230, 339), (357, 353), (440, 356),
                 (523, 353), (650, 339), (826, 305), (880, 291)]
        for i in range(16):
            shade = tint(OAK, .84+.19*sin(i*8.4))
            with m.at(basis=ry(i*22.5)):
                s = np.linspace(-.19, .19, 4)
                y, r = np.array(rings).T[:, :, None]
                m.grid(xyz(r*np.sin(s), y, r*np.cos(s)), shade, WOOD)
        m.lathe([(h, r-9) for h, r in rings], DARK, WOOD, 20)
        for y0 in (52, 205, 675, 828):
            def rad(y):
                return np.interp(y, *zip(*rings))+9.
            m.lathe([(y0+d, rad(y0+d)-u) for d, u in
                     [(-24, 16), (-23, 2), (-19, 0), (19, 0), (23, 3), (24, 16)]],
                    STEEL if tap else IRON, METAL, 32)
            for i in range(8):
                with m.at(basis=ry(i*45)):
                    rivet(m, (0, y0, rad(y0)), 9, BRONZE if tap else IRON)
        for h, s in [(0, -1), (880, 1)]:
            with m.at((0, h, 0), np.diag([1, s, 1])):
                m.lathe([(-30, 0), (-30, 273), (0, 274), (0, 294), (-11, 296)],
                        PINE, WOOD, 28, flip=True)
                m.ring(O, 286, 8, BRONZE, BRASS, 32)
                for x in range(-225, 226, 90):
                    m.box((x, -29, 0), (5, 2, 2*np.sqrt(272**2-x*x)), DARK, WOOD)
        if tap:
            with m.at((0, 854, 0), rx(-90)):
                medallion(m, (0, 54, 0), 137)
                hart(m, (0, 54, 16), 1.1)
                with m.at((0, -141, 0)):
                    m.tube([(0, 0, 0), (0, 0, 144)], 26, GOLD, BRASS, 12, cap=True)
                    m.tube([(0, 0, 124), (0, -16, 152), (0, -46, 156), (0, -76, 156)],
                           [27, 24, 18, 19], BRONZE, BRASS, 10)
                    m.tube([(0, 0, 105), (0, 81, 105)], 12, GOLD, BRASS)
                    m.oval((0, 78, 105), (54, 17, 17), DARK, WOOD)


def lantern(m, p, size=1.):
    with m.at(p, np.eye(3)*size):
        m.lathe([(-156, 0), (-126, 78), (-106, 92), (-99, 92), (-92, 82)], BRONZE, BRASS, 8)
        m.lathe([(-100, 79), (103, 99)], 'ffbf65', LAMP, 8)
        m.lathe([(100, 0), (100, 118), (109, 119), (143, 49), (153, 44),
                 (169, 30), (173, 0)], IRON, METAL, 8)
        for i in range(8):
            with m.at(basis=ry(i*45)):
                m.bar((0, -111, 81), (0, 109, 102), 10, IRON, METAL)
                for side in SIDES:
                    m.bar((0, 0, 93), (side*33, 75*side, 91+side*7), 5, BRONZE, BRASS)
        m.ring((0, 205, 0), 35, 7, BRONZE, BRASS, 10, 5, rx(90))
        m.oval((0, -156, 0), 16, GOLD, BRASS)


def candle(m, h, r=32, foot=0):
    """Place a beeswax taper at the origin. Flame starts at foot + h."""
    if foot:
        m.lathe([(0, 0), (0, 72), (8, 77), (17, 69), (18, 51), (22, 38), (33, 23),
                 (44, 13), (foot-45, 12), (foot-34, 18), (foot-15, 67), (foot-7, 70),
                 (foot, 65), (foot, 0)], BRONZE, BRASS, 20)
        for y in (41, foot-46):
            m.oval((0, y, 0), (24, 19, 24), GOLD, BRASS)
        m.ring((0, foot-5, 0), 68, 3, GOLD, BRASS, 18)
    else:
        m.lathe([(0, 0), (0, r+14), (5, r+14), (12, r+16), (15, r+19), (15, 0)],
                COPPER, BRASS, 14)
    def warp(p, a, y):
        p[:, :, 1] += (np.sin(5*a) + .62*np.cos(8*a))*3.3*(y > h-16)
        p[:, :, 0] += 1.6*np.cos(3*a+y*.013)
        return p
    with m.at((0, foot, 0)):
        m.lathe([(0, r), (h*.5, r*.98), (h-13, r), (h, r+1), (h+1, r*.76),
                 (h-6, r*.44), (h-9, 0)], IVORY, WAX, 26, warp=warp)
        for i, a in enumerate([8, 87, 190, 304, 319]):
            reach = min(.67*h, r*(1.17+.95*cos(i*3.8+h)))
            with m.at(basis=ry(a)):
                m.oval((0, h-reach*.51-4, r-1), (6, reach*.51+2, 4), IVORY, WAX, 7, 5)
                m.oval((0, h-reach-1, r), (5, 7, 4), IVORY, WAX, 7, 4)
        m.tube([(0, h-9, 0), (1, h+12, 1)], 2, SOOT, ROPE, 5)


def cord(m, start, end, sag=48, radius=6, dye=LINEN):
    p = np.linspace(start, end, 17)
    p[:, 1] -= np.sin(np.linspace(0, pi, 17))*sag
    m.tube(p, radius, dye, ROPE, 5)
    return p
