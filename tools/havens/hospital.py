"""Poled crutch, field dressings, seat and the healer's supplies."""
from math import pi
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, LINEN, WOOL, LEATHER, BRASS, METAL, ROPE,
                  LEAF, GLAZE, rx, ry, rz, xyz, tint, bezier)
from craft import (GOLD, BRONZE, IRON, STEEL, OAK, WALNUT, DARK, PINE, HORN,
                   GREEN, ALE, lantern, rivet, strip)

GAUZE, DIM, BAND, RED = 'efe3c9', 'beae93', '948371', '85212a'


def winding(m, profile, n, slant):
    # Successive laps overlap at the back. The fabric kink and rolled
    # edge are actual geometry so the strips also read in silhouette.
    a = np.linspace(-pi, pi, 41)[None, :]
    heights, w, d, x, z = np.array(profile).T
    step = (heights[-1]-heights[0])/n
    for i in range(n):
        low = heights[0]+step*i
        row = np.linspace(0, 1, 6)[:, None]
        y = low+step*(1.34*row-.15)
        y = y+slant*np.sin(a+.61*np.sin(i*3.1))+1.1*np.cos(5*a+.95*i)
        r = 1.4*np.sin(7*a+.4*i)+1.2*np.sin(13*a+.57*i)
        r = r + np.array([-4, 3, 5, 5.3, 6, 4])[:, None]
        xx = (np.interp(y, heights, w)+r)*np.sin(a)+np.interp(y, heights, x)
        zz = (np.interp(y, heights, d)+r)*np.cos(a)+np.interp(y, heights, z)
        folds = xyz(xx, y, zz)
        m.grid(folds, tint(GAUZE, .92+.06*np.cos(4*a+i)), LINEN, wrap=True)
        m.tube(folds[-1], 1.65, DIM, WOOL, 5, loop=True)


def dressing(m):
    def wound(p):
        brow = np.linalg.norm((p-[47, 1741, 101])/[32, 24, 28], axis=1)
        arm = np.linalg.norm((p-[-335, 974, 51])/[45, 50, 37], axis=1)
        return np.maximum(0, 1.38-np.minimum(brow, arm)*.85)
    with m.at(skin='Head', motion=wound):
        winding(m, [(1717, 86, 116, 0, 12), (1745, 85, 112, 0, 12),
                    (1769, 78, 105, 0, 12)], 3, 6)
        with m.at((-78, 1745, -32), ry(-119)):
            m.oval((0, 0, 9), (24, 14, 17), GAUZE, LINEN)
            for s in SIDES:
                with m.at((0, 0, 20), rz(s*19)):
                    m.box((0, -31, -1), (19, 62, 9), DIM, LINEN, 4)
    with m.at(skin='RightForearm', motion=wound):
        winding(m, [(891, 32, 33, -290, 37), (914, 43, 46, -291, 34), (945, 59, 57, -290, 24),
                    (993, 66, 66, -284, 21), (1044, 73, 71, -279, 13)], 6, 12)
        with m.at((-350, 1003, -2), ry(-91)):
            m.box((0, 0, 0), (42, 17, 7), DIM, WOOL, 2)
            m.box((0, 0, 5), (37, 3, 3), STEEL, METAL, 1)
            rivet(m, (13, 0, 7), 5, IRON)


def splint(m):
    # The left boot rests inside two thin ash staves.
    def wound(p):
        d = np.linalg.norm((p-[142, 355, 57])/[47, 52, 33], axis=1)
        return np.maximum(0, 1.4-.92*d)
    with m.at(skin='LeftShin', motion=wound):
        winding(m, [(161, 79, 91, 112, -5), (261, 79, 93, 109, -16),
                    (381, 103, 105, 109, -19), (451, 94, 103, 109, -23)], 8, 15)
        for s in SIDES:
            m.bar((107+s*104, 119, -8), (108+s*126, 471, -29), (18, 53), OAK, WOOD, 5)
        for y, w in [(196, 128), (398, 136)]:
            for j in range(3):
                m.ring((108, y+j*10, -13), (w, 1, w-15), 6, BAND, ROPE, 26, 6, rz(4-j))


def crutch(m):
    # Origin is the ferrule. Cross-grip at 866 mm, armpit pad at 1260.
    strip(m, (0, 226, 0), 28, 430, OAK, WOOD, 14, 5)
    m.lathe([(0, 24), (5, 34), (64, 34), (71, 31)], IRON, METAL, 12)
    for sign in SIDES:
        curve = bezier([(0, 362, sign*12), (0, 625, sign*84), (0, 747, sign*85),
                        (0, 1260, sign*79)], 24)
        m.tube(curve, 21, PINE, WOOD, 12)
    for y in range(361, 482, 11):
        m.ring((0, y, 0), (34, 1, 38+(y-361)*.22), 6, BAND, ROPE, 15)
    with m.at((0, 866, 0), rx(90)):
        strip(m, (0, 0, 0), 18, 221, OAK, WOOD, 11)
        strip(m, (0, 0, 0), 21, 107, DARK, LEATHER, 15)
        for s in SIDES:
            strip(m, (0, s*94, 0), 23, 24, BRONZE, BRASS, 13)
    m.box((0, 1241, 0), (57, 48, 263), WALNUT, WOOD, 9)
    m.box((0, 1272, 0), (78, 56, 278), DARK, LEATHER, 21)
    for s in SIDES:
        m.box((0, 1266, 102*s), (83, 75, 28), BAND, LEATHER, 8)
        rivet(m, (43, 1258, 102*s), 8, BRONZE, X)


def chest(m):
    for j in range(5):
        m.box((0, 52+87*j, 0), (747, 86, 481), PINE if j%2 else OAK, WOOD, 4)
    for s in SIDES:
        m.box((s*283, 228, 0), (54, 451, 496), IRON, METAL, 5)
        for t in SIDES:
            for y in (28, 108, 338, 418):
                rivet(m, (s*283, y, t*249), 8, STEEL, Z)
        m.box((s*370, 255, 0), (21, 83, 163), DARK, LEATHER, 6)
        m.ring((s*383, 242, 0), (37, 1, 68), 9, IRON, METAL, 16, 6, rz(90))
    m.box((0, 450, 0), (751, 16, 482), WALNUT, WOOD, 4)
    m.box((0, 469, 0), (716, 36, 466), '756052', WOOL, 16)
    m.box((0, 363, 249), (121, 93, 19), IRON, METAL, 7)
    m.box((0, 365, 258), (31, 134, 17), BRONZE, BRASS, 3)


def compress(m):
    m.box((0, 0, 0), (51, 53, 62), GAUZE, LINEN, 17)
    m.box((0, -23, 0), (78, 25, 82), DIM, LINEN, 11, ry(8))
    m.box((0, -34, 0), (81, 18, 91), GAUZE, LINEN, 8, ry(-14))


def remedies(m):
    # A bent iron hook shines light across the table and both faces.
    hook = bezier([(-58, 584, -245), (-58, 1440, -245), (-56, 1795, -232),
                   (-46, 1594, -431)], 18)
    m.tube(hook, 12, IRON, METAL, 9)
    m.box((-57, 577, -234), (78, 89, 39), IRON, METAL, 6)
    lantern(m, (-46, 1432, -435), .71)
    for i in SIDES:
        for j in SIDES:
            m.bar((i*351, 2, j*201), (i*306, 582, j*171), (61, 69), WALNUT, WOOD, 4)
        m.box((i*327, 196, 0), (38, 67, 453), OAK, WOOD, 4)
        m.box((0, 543, i*171), (744, 81, 47), OAK, WOOD, 3)
    for j in range(-2, 3):
        m.box((0, 594, j*98), (791, 40, 96), OAK, WOOD, 4)
    with m.at((-88, 614, -49)):
        m.lathe([(0, 0), (0, 81), (14, 95), (89, 169), (103, 172),
                 (106, 164), (28, 92), (24, 0)], BRONZE, BRASS, 32)
        m.ring((0, 102, 0), 169, 6, HORN, BRASS, 32)
        strip(m, (0, 68, 0), 139, 6, '7b7f68', ALE, 32)
        for i in SIDES:
            m.ring((166*i, 89, 0), 41, 5, IRON, METAL, 15, 5, rz(67))
    for k in range(3):
        with m.at((227+(k%2)*89, 614, -136+k*104)):
            m.lathe([(2, 0), (3, 44), (27, 47), (86+k*23, 44), (112+k*23, 22),
                     (163+k*23, 19)], [GREEN, DARK, '61536c'][k], GLAZE, 17)
            m.ring((0, 156+k*23, 0), 21, 6, HORN, GLAZE, 15)
            strip(m, (0, 168+k*23, 0), 17, 15, PINE, WOOD, 11)
    for i in range(4):
        with m.at((i*146-318, 655, 155), ry(i*4) @ rz(90)):
            strip(m, (0, 0, 0), 43, 129, 'd4c6a9', LINEN, 18)
            for r in range(9, 39, 6):
                m.ring((0, 65, 0), r, 2, DIM, WOOL, 13, 4)
    with m.at((-291, 616, -53)):
        m.lathe([(0, 0), (1, 56), (39, 63), (123, 51), (133, 42), (127, 0)], '734b37', GLAZE)
        for i in range(9):
            with m.at(basis=ry(i*40)):
                m.bar((0, 106, 14), (0, 255-i*3, 51), (3, 4), '58522d', WOOD)
                for k in range(4):
                    m.oval((0, 151+22*k, 37+5*k), (7, 27, 9), '536531', LEAF, 7, 4, rx(49))


def apothecary(m):
    from clothes import tailor, drape
    # Folded linen around the healer's hair, tied over her bun.
    def gather(p, a, y):
        c = np.cos(a)
        fold = np.sin(12*a+y*.009)+.51*np.sin(21*a-.021*y)
        width = 4+2*np.sin(.061*y)
        shift = np.clip((1826-y)/95, 0, 1)
        return p + xyz(width*fold*np.sin(a), (c-1)*25*shift+2.7*fold,
                       width*fold*c-23*shift*(1.-c))
    with m.at(skin='Head'):
        m.lathe([(1737, 94, 103), (1743, 114, 116), (1762, 119, 124),
                 (1783, 125, 141), (1822, 123, 164), (1863, 91, 131),
                 (1881, 62, 78), (1892, 0, 0)], DIM, LINEN, 51, warp=gather)
        m.lathe([(1728, 87, 97), (1734, 116, 117), (1742, 123, 119),
                 (1761, 125, 128), (1766, 116, 123)], RED, WOOL, 57, warp=gather)
        for h, w, d in [(1737, 121, 119), (1757, 126, 128)]:
            m.lathe([(h, w, d), (h+4, w, d)], HORN, WOOL, 57, warp=gather)
        with m.at((0, 1748, 126), rx(-12)):
            m.oval((0, 0, 0), (12, 12, 6), BRONZE, BRASS)
            m.ring((0, 0, 4), 11, 1.7, GOLD, BRASS, 13, 5, rx(90))
            m.oval((0, 0, 5), (7, 8, 4), GREEN, GLAZE)
    # A long work apron over the tunic. The top follows the belt and
    # the hanging panel is tied only to the hips.
    cloth = tailor(True)
    with m.at(skin=drape):
        a = np.linspace(-1.06, 1.06, 41)
        y = np.linspace(528, 1092, 41)[:, None]
        angle = a * (1.-.26*np.clip((y-676)/341,0,1))
        p = cloth(angle, y, 34, False)
        p[..., 1] += 18*a*a + 3*np.cos(13*a)
        p[..., 2] += 7*np.sin(15*a+.003*y)+8+np.maximum(697-y,0)*.087
        m.grid(p, 'd5c7ad', LINEN)
        m.grid(p[3:5]+Z*3, RED, WOOL)
        for k in (0, 6, 38):
            m.tube(p[k]+Z*4, 2.9, HORN, WOOL)
        for k in (0, -1):
            m.tube(p[:, k], 4., DIM, WOOL)
        with m.at((99, 909, 210), ry(17) @ rx(-11)):
            m.box((0, 0, 0), (120, 97, 21), WALNUT, LEATHER, 9)
            for x in (-40, 35):
                rivet(m, (x, 25, 14), 6, BRONZE)
                m.ring((x, 89, 0), 16, 3, STEEL, METAL, 11, 5, rx(90))
                m.box((x*.8, 49, 0), (5, 65, 5), STEEL, METAL, 2, rz(-x*.43))
