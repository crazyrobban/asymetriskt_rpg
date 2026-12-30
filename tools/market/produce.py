"""The green stall. The run of baskets dips in the middle to frame the merchant."""
from math import pi, tau, sin, cos
import numpy as np
from mesh import (X, Y, Z, O, SIDES, BRASS, METAL, WOOD, PAINT, ROPE, FRUIT, LEAF, EARTH,
                  GLAZE, LINEN, WOOL, HONEY, LOAF, CHEESE, xyz, rx, ry, rz, tint, rgb,
                  orient, bezier)
from timber import worktop, OAK, PINE, WALNUT, IRON, BRONZE, GILT, HEMP, CORD, pin, ring_band

SAGE, HAZEL, BASIL = '839940', '386433', '598033'
CREAM, CLAY, BLUE = 'f7dca1', 'a44527', '25616b'


def leaf(m, start, end, width, color, up=Y):
    """Fold a pair of curved blades along the central vein."""
    length = np.subtract(end, start)
    with m.at(start, orient(length, up)):
        u = np.linspace(0, 1, 7)[:, None]
        v = np.array([-.96, 0, 1.])[None, :]
        hull = width*np.sin(pi*u)**.74
        p = xyz(hull*(v+.15*np.sin(5*u)), u*np.linalg.norm(length),
                hull*(.54-.37*abs(v)) - width*.31*u*u)
        m.grid(p, tint(color, np.array([.78, 1.21, .94])), LEAF, uv=(v*width, u*120))


def bulb(m, onion, variant):
    # Dry papery skins, a split neck and fine roots at the basal plate.
    if onion:
        profile = [(-67, 0), (-66, 31), (-57, 55), (-35, 75), (-8, 82), (16, 79),
                   (36, 68), (59, 39), (81, 20), (131, 12)]
        color = ['d57b36', 'b3542a', 'ce6b31'][variant%3]
        grooves = 12
    else:
        profile = [(-50, 0), (-49, 37), (-41, 52), (-28, 62), (-6, 65),
                   (17, 58), (32, 46), (48, 23), (76, 11), (103, 10)]
        color = ['ffebca', 'eed0ac', 'ffe4b6'][variant%3]
        grooves = 8
    a = np.linspace(0, tau, 25)[None, :]
    h, r = np.array(profile).T[:, :, None]
    stripe = np.cos(a*grooves+h*.018)
    f = (1.+stripe*.021) if onion else (.95+.094*stripe)
    skin = tint(color, 1+stripe*(.07 if onion else .115) - np.maximum(0, h-52)*.003)
    m.grid(xyz(r*f*np.sin(a), h, r*f*np.cos(a)), skin, EARTH, wrap=True,
           uv=(a*65, h))
    for k in range(5):
        with m.at((0, h[0, 0], 0), ry(k*72)):
            m.tube([(0, 5, 6), (0, -8, 10), (3, -13-3*(k%3), 15)], [4, 2.8, .8],
                   CORD, ROPE, 4)
    for k in range(3):
        with m.at(basis=ry(120*k)):
            leaf(m, (0, 73, 9), (12, 144, 22), 10, 'ac763a', Z)


def strings(m, rng):
    # Alternating twists nest the cloves on both sides of the plait.
    for i, count in enumerate([6, 7, 5, 6]):
        onion = i < 2
        step = 118 if onion else 103
        with m.at((1585-i*288, 2388, -856), rz(2.5*sin(6.7*i)),
                  motion=lambda p: np.maximum(0., 2388-p[:, 1])*.00029):
            m.tube([(0, 71, -157), (0, 76, -120), (0, 32, -40), (0, 0, 0),
                    (0, -count*step-111, 0)], 14, HEMP, ROPE)
            for k in range(3):
                t = np.linspace(0, count, 3*count+1)
                a = t*pi + k*tau/3
                m.tube(xyz(13*np.cos(a), -t*step-30, 13*np.sin(a)), 10,
                       [HEMP, CORD, 'b5a960'][k], ROPE, 5)
            for y in [-18, -33, -48]:
                m.ring((0, y, 0), 24, 8, CORD, ROPE, 10, 4)
            for j in range(count):
                with m.at((0, -188-j*step, 0), ry(151*j+i*47)):
                    scale = rng.uniform(.87, 1.05)
                    with m.at((0, 0, 59), rx(-24)*scale):
                        bulb(m, onion, i+j)


def balance(m):
    # The chains and pans all meet the ends of the same tilted balance beam.
    pivot = np.array([-1173, 2085, -537])
    with m.at(pivot):
        m.tube([(0, 118, 0), (0, 442, 0), (0, 443, -560),
                (0, 372, -560)], 14, IRON, METAL)
        m.box((0, 415, -560), (96, 33, 99), IRON, METAL, 4)
        m.bar((0, 225, -513), (0, 440, -164), 20, IRON, METAL, 3, X)
        m.ring((0, 85, 0), 47, 9, BRONZE, BRASS, 18, 6, rx(90))
        m.lathe([(-152, 0), (-111, 22), (-88, 14), (-70, 32), (10, 25), (49, 16)],
                'cea257', BRASS, 14)
        # Encode the signed lever arm in the negative half of UV2.y.
        # Every link and the whole pan translate by the height of their hook.
        with m.at(basis=rz(-3), motion=lambda p: (p[:, 0]-pivot[0])*.001-1.):
            for sign in SIDES:
                with m.at(basis=np.diag([sign, 1, 1])):
                    m.tube([(0, 0, 0), (58, 2, 0), (113, 15, 0), (241, 53, 0),
                            (354, 58, 0), (436, 32, 0)], [22, 23, 16, 14, 11, 14],
                           GILT, BRASS, 8)
                    m.tube(bezier([(127, 21, 0), (375, -40, 0), (398, 136, 0), (469, 72, 0),
                                   (427, 58, 0)], 13), 7, BRONZE, BRASS)
                    m.oval((436, 32, 0), (19, 28, 19), BRONZE, BRASS)
                    m.ring((436, 5, 0), 20, 5, GILT, BRASS, 12, 5, rx(90))
            m.oval(O, (66, 66, 35), BRONZE, BRASS, 18, 8)
            m.ring((0, 0, 27), 48, 6, GILT, BRASS, 18, 5, rx(90))
            m.oval((0, 0, 37), (25, 25, 12), BLUE, GLAZE, 12, 6)
        for side in SIDES:
            hook = rz(-3) @ [436*side, -8, 0]
            with m.at(hook, motion=hook[0]*.001-1.):
                for i in range(3):
                    with m.at(basis=ry(120*i)):
                        start = np.array([0, 0, 10])
                        end = np.array([0, -421, 229])
                        along = orient(end-start, X)
                        for j in range(11):
                            p = start+(end-start)*((j+.5)/11)
                            m.ring(p, (12, 1, 25), 3.3, GILT if j%2 else BRONZE,
                                   BRASS, 9, 4, along @ ry(72*(j%2)) @ rx(90))
                        m.oval(end, 11, BRONZE, BRASS, 7, 4)
                m.lathe([(-525, 0), (-519, 73), (-498, 120), (-456, 201), (-422, 231),
                         (-420, 226), (-449, 197), (-492, 115), (-512, 76), (-518, 0)],
                        'd7a24e', BRASS, 28)
                for y, r in [(-423, 230), (-454, 200), (-510, 99)]:
                    m.ring((0, y, 0), r, 5.5, BRONZE, BRASS, 28, 4)
                m.oval((0, -528, 0), (22, 21, 22), GILT, BRASS, 10, 5)


def crate(m, dye):
    # Three slats and two proud corner cleats, with a split handhold at each end.
    m.box((0, 18, 0), (699, 34, 583), WALNUT, WOOD, 5)
    for side in SIDES:
        for i in range(3):
            y = 33+54*i
            color = PINE if i != 1 else dye
            m.box((0, y, 307*side), (728, 48, 23), color, PAINT if i==1 else WOOD, 5, cuts=6)
        for k in SIDES:
            m.box((side*334, 99, k*278), (48, 189, 47), OAK, WOOD, 5)
            m.box((side*314, 88, k*327), (62, 172, 20), OAK, WOOD, 4)
            for y in (35, 141):
                pin(m, (side*314, y, k*338), 7, IRON, k*Z)
            m.box((side*366, 125, k*181), (26, 56, 213), PINE, WOOD, 6)
        m.box((side*366, 47, 0), (26, 87, 617), PINE, WOOD, 6)
        m.box((side*366, 173, 0), (26, 30, 617), PINE, WOOD, 6)
        # Tied rope handles slacken in the middle.
        path = bezier([(side*144, 139, 313*side), (side*152, -27, 375*side),
                       (-side*152, -27, 375*side), (-side*144, 139, 313*side)], 18)
        m.tube(path, 13, HEMP, ROPE, 7)
        for j in SIDES:
            m.ring((j*144, 139, 320*side), 16, 5, IRON, METAL, 11, 5, rx(90))


def basket(m, height=152, radius=308):
    with m.at(basis=np.diag([radius/308, height/152, radius/308])):
        m.lathe([(2, 0), (2, 207), (23, 237), (79, 275), (144, 298), (146, 285),
                 (82, 264), (32, 218), (21, 0)], '734425', WOOD, 36)
        for j in range(28):
            with m.at(basis=ry(j*360/28)):
                m.tube([(0, 4, 204), (0, 23, 238), (0, 79, 276), (0, 144, 296)],
                       8, 'c38b4c', ROPE, 5)
        # Each bent willow ribbon alternates in front of and behind the ribs.
        a = np.linspace(0, tau, 113)[None, :]
        for i in range(8):
            y = 26+15*i+np.array([[-8], [-5], [4], [7]])
            radius = np.interp(y, [16, 79, 144], [238, 280, 305])
            radius += np.array([[-3], [0], [0], [-4]])
            rad = radius+9*np.cos(a*14+i*pi)
            m.grid(xyz(rad*np.sin(a), y, rad*np.cos(a)), 'bc864d' if i%2 else 'dda866',
                   WOOD, uv=(y+49*i, a*281), wrap=True)
        for offset in SIDES:
            a = np.linspace(0, tau, 169)
            radius = 301+offset*7*np.sin(a*36)
            m.tube(xyz(radius*np.sin(a), 149+offset*7*np.cos(a*36), radius*np.cos(a)),
                   11, HEMP, ROPE, 6, loop=True)


def orchard(m, kind, i):
    # Depressed calyx and dimpled crown on the apple, a leaning neck on the
    # pear and a finer, pitted rind on the citrus.
    if kind == 'apple':
        profile = [(-50, 0), (-59, 27), (-47, 50), (-17, 66), (16, 74),
                   (39, 67), (55, 53), (61, 32), (51, 15), (43, 0)]
        dye = ['b62618', 'ba4223', '931523', 'cf5227', '9e1d1b'][i%5]
        color = tint(dye, np.array([.62, .68, .93, 1, 1, 1.13, 1.15, 1., .86, .48])[:, None])
        tip = np.array([13, 91, -6])
    elif kind == 'pear':
        profile = [(-75, 0), (-82, 35), (-68, 61), (-39, 73), (-12, 72),
                   (26, 60), (60, 39), (81, 31), (99, 22), (93, 0)]
        dye = ['9caa32', 'c3a035', '8b9b2e', 'bbaa38'][i%4]
        color = tint(dye, np.array([.64, .81, .97, .98, 1.04, 1.08, .96, .9, .8, .51])[:, None])
        tip = np.array([25, 137, 8])
    else:
        profile = [(-63, 0), (-58, 31), (-41, 54), (-12, 68), (19, 67), (42, 55),
                   (56, 36), (63, 15), (61, 0)]
        dye = ['e88520', 'e89326', 'd96c15', 'cd741c'][i%4]
        color = tint(dye, np.array([.72, .89, .93, 1, 1, 1.08, 1.1, 1., .7])[:, None])
        tip = np.array([5, 76, 2])

    def warp(p, angle, h):
        lobes = np.cos(5*angle+.012*h)
        if kind == 'pear':
            p[:, :, 0] += np.clip(h, 0, 96)**2*.0018
        p[:, :, 1] += lobes*2.7*np.sin(pi*np.linspace(0, 1, len(h)))[:, None]
        p[:, :, ::2] *= (1+.025*lobes)[..., None]
        return p

    # The sunward cheek ripens first. Mirror the colour at the cut UV seam.
    angle = np.linspace(0, tau, 17)
    row = np.linspace(0, 1, len(profile))[:, None]
    cheek = .5+.5*np.cos(angle+row*.88+i*2.39)
    blush = cheek**3 * np.sin(pi*row)**1.5
    if kind == 'pear':
        ripe = 'cb572b'
        blush *= .46+.12*(i%4)
    elif kind == 'apple':
        ripe = 'ec9e36'
        blush *= .23+.10*(i%5)
    else:
        ripe = 'f7af3c'
        blush *= .41
    color = color*(1-blush[..., None]) + rgb(ripe)*blush[..., None]
    arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(profile, axis=0), axis=1))]
    m.lathe(profile, color, FRUIT, 16, warp=warp, uv=(angle*58, arc[:, None]))
    m.tube([(16 if kind == 'pear' else 0, profile[-1][0]-8, 0), tip], [5.4, 3.2],
           HAZEL if kind == 'orange' else WALNUT, WOOD, 6, cap=True)
    if i%3 != 1:
        leaf(m, tip-Y*14, tip+[67+(i%3)*9, 9-i%4*11, -22], 21, HAZEL if i%2 else BASIL)
    if kind == 'orange':
        for k in range(4):
            with m.at(basis=ry(k*90)):
                leaf(m, (0, 67, 0), (0, 59, 23), 6, SAGE)


def apples(m, rng):
    crate(m, '8e2c22')
    j = 0
    for layer in range(3):
        for x in range(5-layer):
            for z in range(4-layer):
                if layer == 2 and (x, z) in [(0, 1), (2, 0)]:
                    continue
                pos = [(x-2+layer*.5)*136, 91+layer*104, (z-1.5+layer*.5)*138]
                basis = ry(rng.uniform(0, 360)) @ rz(rng.uniform(-33, 37))
                with m.at(pos+rng.uniform(-9, 9, 3), basis*rng.uniform(.91, 1.02)):
                    orchard(m, 'apple', j)
                j += 1


def heap(m, kind, rng):
    basket(m)
    i = 0
    for height, r, count in [(95, 188, 9), (102, 43, 2), (194, 139, 6), (231, 15, 1)]:
        for j in range(count):
            angle = tau*(j+.48*height/190)/count
            p = [sin(angle)*r, height, cos(angle)*r]+rng.uniform(-8, 8, 3)
            tilt = rng.uniform(-42, 33) if height < 200 else rng.uniform(-8, 21)
            with m.at(p, (ry(rng.uniform(0, 360)) @ rz(tilt))*rng.uniform(.86, .98)):
                orchard(m, kind, i)
                i += 1


def grapes(m, rng):
    crate(m, '415452')
    # A bed of broad leaves beneath the bunches.
    for j in range(17):
        angle = j*tau/17
        with m.at(basis=ry(angle*180/pi)):
            leaf(m, (0, 110, 117), (0, 183+(j%3)*18, 317), 88, [HAZEL, BASIL, SAGE][j%3])
    for i, x in enumerate([-242, -81, 81, 242]):
        for j in range(3):
            z = -175+j*172
            # Mostly dark berries, with lighter, waxy bloom on the side in the sun.
            dye = ['693559', '55305b', '7f3549', '614169', '69335e'][(3*i+j)%5]
            with m.at((x, 165+39*(j==1)+32*(i==2), z), rz(rng.uniform(-36, 36))):
                for h, r, count in [(-94, 12, 2), (-48, 36, 4), (0, 61, 6), (51, 60, 6), (81, 23, 2)]:
                    for k in range(count):
                        a = (k+h/89.)*tau/count
                        pos = np.array([sin(a)*r, h, cos(a)*r])+rng.uniform(-5, 5, 3)
                        m.oval(pos, (31, 35, 31), tint(dye, rng.uniform(.78, 1.28)),
                               FRUIT, 10 if h>=0 else 8, 7 if h>=0 else 5)
                m.tube([(0, 58, 0), (-5, 99, 2), (14, 130, -3)], 5, CORD, WOOD, 5)
                if (i+j)%3 == 1:
                    for angle in [10, 64, 109]:
                        with m.at((10, 120, 0), ry(angle)):
                            leaf(m, O, (0, -31, 90), 33, HAZEL)


def loaf(m, long=False):
    # Cut into the crown itself. Surface UVs double as the scoring template.
    with m.at(basis=np.diag([1.37, .82, .67]) if long else np.eye(3)):
        a = np.linspace(0, tau, 53)[None, :]
        r = np.r_[0, 111, 143, np.linspace(151, 0, 26)][:, None]
        h = 25+106*np.sqrt(np.maximum(0., 1.-(r/151)**2))
        h[:3, 0] = [0, 0, 12]
        turn = -.43 if long else .55
        u = r*np.sin(a-turn)
        v = r*np.cos(a-turn)
        cut = (u-6*np.cos(v*.023)+34) % 68-34
        cuts = np.hypot(cut/15., v/117.)
        cuts = np.where((h < 25) | (abs(u) > 102), 2., cuts)
        h = h-11*np.exp(-3.2*cuts**2)+3.5*np.exp(-6.*(cuts-.96)**2)
        dye = 'b8692d' if long else 'a95824'
        color = tint(dye, np.interp(h, [0, 16, 65, 110, 131], [.68, .93, 1.18, 1., .89]))
        m.grid(xyz(r*np.sin(a), h, r*np.cos(a)), color, LOAF, uv=(u, v), wrap=True)


def cheese(m):
    # Remove a wedge, exposing a pale paste and a few small eyes on either cut.
    a = np.linspace(.91, tau-.91, 24)[None, :]
    h = np.array([0, 1, 7, 10, 78, 85, 90, 91])[:, None]
    r = np.array([0, 88, 98, 99, 99, 95, 92, 0])[:, None]
    rind = tint('d98723', np.array([.48, .69, .71, .81, .91, 1., 1.2, 1.14])[:, None])
    m.grid(xyz(r*np.sin(a), h, r*np.cos(a)), rind, CHEESE, uv=(a*96, h))
    for sign in SIDES:
        with m.at(basis=ry(sign*52.14)):
            m.grid(xyz(0, h, r*np.array([[0, 1]])), 'ffdb83', CHEESE, flip=sign<0)
            for x, y, r_hole in [(78, 31, 5), (30, 67, 6), (64, 54, 7), (21, 21, 4)]:
                m.oval((0, y+sign*(x%7), x+4*sign), (1.5, r_hole, r_hole), 'ba6c20', CHEESE, 8, 4)


def sample_wedge(m):
    # A thin slice with its rind intact on the arc.
    a = np.linspace(-.37, .37, 10)[None, :]
    h = np.array([0, 0, 2, 15, 17, 17])[:, None]
    r = np.array([0, 73, 76, 76, 73, 0])[:, None]
    m.grid(xyz(r*np.sin(a), h, r*np.cos(a)), 'f6c465', CHEESE, uv=(a*72, h))
    for sign in SIDES:
        with m.at(basis=ry(sign*21.2)):
            m.grid(xyz(0, h, r*np.array([[0, 1]])), 'ffdb83', CHEESE, flip=sign<0)
    for x, z, size in [(9, 60, 6), (-9, 53, 5), (-1, 25, 4)]:
        m.oval((x, 17, z), (size, 1.4, size), 'b97727', CHEESE, 8, 4)


def breadboard(m):
    # Keep the counter open in front of the shopkeeper.
    m.box((0, 19, 0), (585, 38, 548), PINE, WOOD, 15, cuts=5, top_cuts=(24, 21))
    for s in SIDES:
        with m.at((0, 18, s*274)):
            for x in (-263, 263):
                pin(m, (x, 0, 0), 7, BRONZE, Z*s)
    with m.at((-98, 39, -100), ry(-13)):
        loaf(m)
    with m.at((35, 39, 133), ry(3)):
        loaf(m, True)
    with m.at((147, 39, -137), ry(18)):
        cheese(m)
    for x, z, angle in [(159, -102, 14), (242, -66, 6)]:
        with m.at((x, 39, z), ry(angle)):
            sample_wedge(m)
    # A few broken crumbs, concentrated close to the scored crust.
    rng = np.random.default_rng(59)
    for x, z in [(-98, 192), (179, 221), (-58, 42)]:
        for i in range(9):
            size = rng.uniform(1.7, 4.7)
            p = (x+rng.uniform(-36, 36), 38+.21*size, z+rng.uniform(-15, 14))
            m.oval(p, (size, .74*size, size*1.35), ['c2742d', 'f4c16a'][i%2],
                   EARTH, 5, 3, ry(29*i))
    # A fresh sprig of sage at one end of the board.
    with m.at((-208, 43, 105), ry(-30)):
        m.tube([(0, 1, 0), (3, 5, 65), (-3, 8, 130)], 3, HAZEL, LEAF, 5)
        for i in range(7):
            leaf(m, (0, 3+i, i*17), (41*(-1)**i, 9+i, 31+i*17), 12, [SAGE, HAZEL, BASIL][i%3])


def jug(m, dye):
    m.lathe([(0, 0), (0, 84), (15, 92), (30, 82), (71, 119), (142, 136),
             (191, 131), (233, 101), (277, 59), (310, 52), (342, 58),
             (349, 47), (332, 42), (279, 40), (252, 47), (243, 0)], dye, GLAZE, 24)
    ring_band(m, 341, 62, 17, CREAM, GLAZE, 24)
    ring_band(m, 160, 138, 37, CREAM, GLAZE, 24)
    for h in (123, 197):
        m.ring((0, h, 0), 134, 5, 'c99b50', GLAZE, 24, 5)
    for i in range(12):
        with m.at(basis=ry(30*i)):
            m.box((0, 160, 138), (19, 19, 4), dye, GLAZE, 1., rz(45))
    ear = bezier([(0, 299, 47), (0, 340, 167), (0, 274, 222), (0, 217, 171), (0, 185, 113)])
    m.tube(ear, 17, dye, GLAZE, 7)


def honey(m, dye):
    m.lathe([(0, 0), (0, 59), (10, 70), (126, 79), (154, 59), (178, 61), (180, 0)],
            dye, HONEY, 20)
    # Tied linen lid, with short, fluted overhang.
    def cover(p, a, y):
        wave = np.cos(12*a)
        return p+xyz(wave*np.sin(a)*5, np.sin(7*a)*5, wave*np.cos(a)*5)

    m.lathe([(122, 97), (156, 72), (162, 68), (181, 71), (191, 53), (188, 0)],
            CREAM, LINEN, 36, warp=cover)
    m.ring((0, 157, 0), 73, 7, CORD, ROPE)
    m.oval((0, 57, 76), (33, 33, 7), 'a83425', WOOL, 10, 5)
    m.ring((0, 57, 82), 23, 3, GILT, BRASS, 6, 4, rx(90))


def shelves(m):
    for side in SIDES:
        with m.at((1210*side, 997, -823)):
            m.box(O, (1213, 53, 488), OAK, WOOD, 9, cuts=8, top_cuts=(29, 12))
            m.box((0, -31, 218), (1222, 48, 69), WALNUT, WOOD, 7)
            for x in [-463, 463]:
                m.bar((x, -41, 183), (x, -442, -254), 57, OAK, WOOD, 4, X)
                pin(m, (x, -36, 254), 11, BRONZE)
    for x, y, a, dye in [(-1617, 1.03, -62, BLUE), (-1359, .88, -15, CLAY),
                          (-838, 1.02, 76, '638052'), (786, .83, 22, BLUE), (1656, .86, 51, CLAY)]:
        with m.at((x, 1024, -887), ry(a)*y):
            jug(m, dye)
    for i in range(4):
        with m.at((957+157*i, 1024, -713-i%2*72), ry((i-2)*9)):
            honey(m, ['b45622', '8a3231', 'e18c20', 'db6023'][i])
    # Nested brass weights beside the balance.
    with m.at((-1158, 1026, -682)):
        m.box((0, 18, 0), (391, 38, 167), WALNUT, WOOD, 5)
        for i in range(4):
            w, h = 63-10*i, 119-i*21
            with m.at((-125+i*111-8*i*i, 33, 0)):
                m.lathe([(0, w), (9, w+3), (h, w*.84), (h+7, w*.7), (h+9, 0)], BRONZE, BRASS, 14)
                m.ring((0, h*.73, 0), w*.9, 3, GILT, BRASS, 14, 4)
                m.oval((0, h+16, 0), (.36*w, 19, .36*w), GILT, BRASS, 9, 5)


def provisions(m):
    worktop(m)
    rng = np.random.default_rng(433)
    balance(m)
    strings(m, rng)
    shelves(m)
    with m.at((-1360, 1031, 1066), ry(1)):
        apples(m, rng)
    for s, fruit in zip(SIDES, ['pear', 'orange']):
        with m.at((s*640, 1030, 1024+s*22), ry(17*s)):
            heap(m, fruit, rng)
    with m.at((1360, 1031, 1079), ry(-3)):
        grapes(m, rng)
    with m.at((0, 1031, 1061), ry(-5)):
        breadboard(m)


def grain(m):
    """The coopered lid supports an open sack of wheat and a turned scoop."""
    def folds(p, a, h):
        lip = .3+.7*np.minimum(1., np.abs(h-190)/157)
        wave = np.sin(12*a+.015*h)+.56*np.cos(5*a-.013*h)
        p[..., 0] += 11*lip*wave*np.sin(a)
        p[..., 1] += h*.035*np.sin(3*a+.02*h)
        p[..., 2] += 9*lip*wave*np.cos(a)
        return p

    with m.at((0, 956, 0), ry(17)):
        m.lathe([(0, 0), (0, 152), (13, 184), (47, 205), (88, 209), (208, 185),
                 (249, 191), (312, 165), (322, 158), (349, 161), (360, 153), (322, 133)],
                'cea167', LINEN, 44, warp=folds)
        m.lathe([(255, 175), (256, 200), (277, 198), (314, 179), (351, 181),
                 (371, 158), (363, 144), (321, 131), (286, 130)], 'e4bf8a', LINEN, 44, warp=folds)
        for h, r in [(101, 212), (136, 208), (266, 205)]:
            m.lathe([(h, r), (h+12, r-2)], '266657', WOOL, 44, warp=folds)
        for h in (235, 244):
            m.ring((0, h, 0), 194, 7.5, CORD, ROPE, 34, 6)
        for s in SIDES:
            m.tube(bezier([(0, 237, 195), (s*70, 258, 228), (s*76, 158, 238),
                           (s*14, 228, 191)]), 7, HEMP, ROPE)
            m.tube([(0, 239, 195), (s*23, 201, 218), (s*39, 134, 219)], 6, HEMP, ROPE)
        m.oval((0, 233, 201), (24, 15, 15), CORD, ROPE)
        # A mound with individually angled kernels showing through the folded lip.
        m.lathe([(261, 161), (322, 153), (355, 117), (378, 71), (390, 0)],
                'cc8730', EARTH, 30)
        rng = np.random.default_rng(42)
        for i in range(172):
            angle = i*2.39996
            r = 10.*np.sqrt(i)
            h = np.interp(r, [0, 71, 117, 153], [390, 378, 355, 322])
            pos = (r*sin(angle), h+rng.uniform(-2, 4), r*cos(angle))
            m.oval(pos, (6, 6, 12), tint('edb548', rng.uniform(.86, 1.15)),
                   EARTH, 6, 4, ry(rng.uniform(0, 180)) @ rx(9+26*r/132))
        with m.at((-52, 409, -45), ry(-16) @ rz(33) @ rx(-29)):
            scoop(m)


def scoop(m):
    """Hollow, carved bowl, with the bottom buried in the grain."""
    # The handle joins the underside of the bowl, with two small peened pins.
    for y, z in [(57, -18), (70, -9)]:
        pin(m, (0, y, z), 4, GILT, normal=(0, -.55, .83))
    with m.at((0, 0, -24)):
        def bend(p, a, h):
            p[..., 2] += np.interp(h, [48, 60, 85], [-14, -11, 0])
            return p
        m.lathe([(48, 0), (53, 12), (65, 16), (78, 20), (96, 19), (213, 16),
                 (224, 18), (235, 25), (248, 19), (251, 0)], OAK, WOOD, 18, warp=bend)
        for y, r in [(101, 19), (213, 16)]:
            m.ring((0, y, 0), r, 4, BRONZE, BRASS, 18, 5)
    z, r = np.array([(-42, 0), (-38, 27), (-31, 42), (-17, 58),
                     (-4, 65), (1, 64), (3, 60), (1, 57), (-13, 51),
                     (-23, 37), (-29, 22), (-31, 0)]).T[:, :, None]
    angle = np.linspace(0, tau, 27)
    p = xyz(r*np.cos(angle), 1.32*r*np.sin(angle), z)
    m.grid(p, PINE, WOOD, uv=(p[..., 0], p[..., 1]), wrap=True)
    # A few kernels rest low inside the bowl.
    m.oval((0, -31, -10), (40, 34, 12), 'd7962f', EARTH)
    for i in range(19):
        t = i*2.39996
        a = 8.6*np.sqrt(i)
        m.oval((a*sin(t), -28+a*.84*cos(t), 4-.16*a), (5, 10, 5),
               'f7c75f' if i%2 else 'e6ad3b', EARTH, 6, 4, rz(29*i))
