"""Harvest equipment in millimetres. Sheaves are centred on the binding."""
from math import pi
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, LINEN, WOOL, LEATHER, BRASS, METAL, ROPE,
                  LEAF, rx, ry, rz, xyz, tint, bezier)
from craft import (GOLD, BRONZE, IRON, OAK, WALNUT, DARK, PINE, HORN, rivet, strip)

REED, STRAW, SUN, STEM = 'b17d35', 'd4a84e', 'e7bb5c', '928548'
CORD, CORN, LEAVES = '896136', 'da9925', '736533'


def strawhat(m):
    with m.at((0, 1742, 0), rx(-5), skin='Head'):
        # The plait follows the scoop of the brim and crown.
        def shape(p, a, y):
            x, _, z = np.moveaxis(p, -1, 0)
            edge = (x*x+z*z)/(241*241)
            return p+xyz(0, edge*(15*np.cos(a*2.)-29+5*np.sin(a*3.)), 0)
        m.lathe([(-6, 236, 243), (0, 217, 224), (10, 161, 168),
                 (16, 117, 124), (76, 107, 114), (87, 94, 101),
                 (101, 69, 76), (105, 0, 0)], REED, ROPE, 49, warp=shape)
        a = np.linspace(-pi, pi, 65)
        for k, r in enumerate(range(113, 243, 9)):
            p = xyz(r*np.sin(a), (241-r)*.17, (r+7)*np.cos(a))
            edge = 4 if r < 232 else 6
            m.tube(shape(p, a, 0), edge, STRAW if k % 3 else REED, ROPE, 5, loop=True)
        for i in range(6):
            m.ring((0, 37+i*9, 0), (117-i*2.7, 1, 126-i*2.7), 5, STRAW, ROPE, 40, 5)
        m.lathe([(8, 118, 127), (21, 123, 130), (43, 120, 127)], '6c3528', LINEN, 37)
        m.ring((0, 36, 0), (121, 1, 127), 3.8, HORN, ROPE, 40)
        with m.at((99, 21, 79), ry(55)):
            for i in range(6):
                with m.at(basis=rz(i*60)):
                    m.oval((0, 9, 3), (6, 11, 4), 'f1dcbe', LINEN, 6, 4)
            m.oval((0, 0, 9), (8, 7, 6), CORN, WOOL)


def scythe(m):
    # The tip crosses the ground in front of the worker. Handles follow
    # the pegs in harvest.gd. The ferrule and blade stay close to the earth.
    heel = (416, 79, -1008)
    shaft = bezier([heel, (113, 630, -796), (88, 940, -283), (-262, 1201, -257)], 29)
    m.tube(shaft, 21, PINE, WOOD, 13, cap=True)
    for end, start in [((337, 902, -438), shaft[16]), ((-294, 1202, -336), shaft[-1])]:
        m.bar(start, end, (38, 38), OAK, WOOD, 4)
    for p, r in [((285, 902, -438),rz(90)), ((-294, 1202, -296),rx(90))]:
        with m.at(p, r):
            strip(m, (0, 0, 0), 22, 152, WALNUT, WOOD, 12)
            strip(m, (0, 0, 0), 24, 104, DARK, LEATHER, 15)
            for s in SIDES:
                strip(m, (0, 64*s, 0), 26, 13, BRONZE, BRASS, 13)
    m.tube(shaft[:4], 24, IRON, METAL, 11, cap=True)
    m.box((407, 59, -1026), (56, 71, 66), IRON, METAL, 5)
    rivet(m, (430, 58, -1027), 13, BRONZE, X)
    curve = bezier([(425, 42, -1052), (165, 37, -1138), (-153, 43, -1224), (-413, 97, -1111)], 28)
    t = np.linspace(0, 1, len(curve))
    width = 64*(1-t*t)+19*np.sin(pi*t)+1
    edge = curve+xyz(0, 2, width)
    m.grid(np.stack((curve, edge)), '6c7477', METAL)
    m.grid(np.stack((edge, edge+xyz(0, 2, width*.17))), 'd8e0de', METAL)
    m.tube(curve, 4, IRON, METAL, 5, cap=True)


def rake(m):
    # Combined wood and bone hay rake.
    a = (0, 83, -1162)
    b = (-69, 1314, -114)
    m.bar(a, b, (36, 36), PINE, WOOD, 6)
    m.box(a, (625, 49, 48), OAK, WOOD, 5)
    for k in range(-6, 7):
        m.bar((45*k, 92, -1152), (46*k, 5, -1189), 12, HORN, WOOD, 2)
    for s in SIDES:
        m.bar((s*251, 89, -1162), (-10, 275, -997), (18, 19), WALNUT, WOOD)
    m.oval(b, 23, BRONZE, BRASS)


def bunch(m, flax):
    rng = np.random.default_rng(216)
    colors = ['8180c8', '9184d5', '9583d7'] if flax else [CORN, STRAW, SUN]
    stem = '5f803e' if flax else STEM
    m.lathe([(-424, 0), (-405, 151), (-130, 123), (0, 94),
             (227, 119), (322, 143), (345, 0)], stem if flax else REED, ROPE, 19)
    for i in range(89):
        r = (i/89.)**.28
        with m.at(basis=ry(i*137.5)):
            ear = np.array([0, rng.uniform(319, 459), r*rng.uniform(138, 197)])
            root = (0, -rng.uniform(394, 465), 167*r)
            m.tube([root, (0, -122, 134*r), (0, 0, 105*r), (8, 94, 113*r), ear],
                   5.2, tint(stem if flax else STRAW, rng.uniform(.72, 1.14)), WOOD, 5, cap=True)
            with m.at(ear, rx(rng.uniform(4, 33)) @ rz(rng.uniform(-15, 15))):
                dye = colors[i % 3]
                if flax:
                    for k in range(5):
                        with m.at(basis=ry(k*72)):
                            m.oval((0, 0, 13), (11, 4, 15), dye, LEAF, 5, 3, rx(-24))
                    m.oval((0, 6, 0), 7, HORN, LEAF, 5, 3)
                else:
                    m.oval((0, 36, 0), (14, 52, 16), dye, LEAF, 6, 4)
                    for k in range(3):
                        with m.at(basis=ry(k*120)):
                            m.bar((0, 29, 9), (0, 106, 19), 3.1, SUN, LEAF)
    for j in range(5):
        m.ring((0, j*11-21, 0), 115, 7, CORD if j%2 else 'b09162', ROPE, 22, 5, rz(5-j))
    m.oval((0, 0, 118), (16, 17, 15), CORD, ROPE)


def sheaf(m):
    bunch(m, False)


def flax(m):
    bunch(m, True)
