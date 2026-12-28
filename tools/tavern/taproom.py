"""Joinery, table settings, back bar, celebration mugs and chandeliers."""
from math import cos, sin, tau, pi
import numpy as np
from mesh import (X, Y, Z, O, SIDES, LINEN, WOOL, VELVET, BRAID, LEATHER, BRASS, METAL,
                  WOOD, PAINT, ROPE, FRUIT, LEAF, EARTH, GLAZE, LAMP, DAMASK, STITCH,
                  HONEY, LOAF, CHEESE, xyz, rx, ry, rz, orient, bezier, smooth, tint)
from craft import (GOLD, BRONZE, COPPER, GREEN, WINE, BLUE, IVORY, HORN, IRON, STEEL, SOOT,
                   OAK, WALNUT, DARK, PINE, MAHOGANY, GLASS, FOAM, ALE, WAX, RUG, SLATE,
                   ENAMEL, SILK, strip, rivet, medallion, hart, cask, candle, cord)


def stein(m):
    """Amber ale in a thick, fluted glass tankard bound with gilt brass."""
    # A scalloped foot, rolled rim and a curl of hammered metal at the thumb.
    m.lathe([(0, 0), (0, 76), (3, 83), (10, 86), (14, 86), (19, 84), (25, 77),
             (28, 76), (30, 0)], BRONZE, BRASS, 40)
    for h, r in [(9, 86), (22, 79), (40, 77), (175, 83), (190, 84)]:
        m.ring((0, h, 0), r, 2.4, GOLD, BRASS, 40)
    def facets(p, a, y):
        cut = 2.9*np.cos(a*16)*smooth(35, 57, y)*smooth(174, 154, y)
        return p+xyz(cut*np.sin(a), 0, cut*np.cos(a))
    profile = [(21, 74), (31, 77), (39, 77), (51, 76), (65, 75), (102, 75.5),
               (132, 78), (154, 80), (166, 82), (192, 83)]
    m.lathe(profile, 'ed8923', ALE, 112, warp=facets)
    for y, r in [(24, 77), (175, 84)]:
        strip(m, (0, y+7, 0), r+1, 15, 'b96724')
        for i in range(14):
            with m.at(basis=ry(i*360/14)):
                rivet(m, (0, y+7, r+1), 3.2)
    for i in range(2):
        with m.at(basis=ry(180*i)):
            medallion(m, (0, 108, 78), 34, '472013')
            hart(m, (0, 108, 90), .293)
    with m.at(basis=ry(90)):
        grip = bezier([(0, 166, 76), (0, 195, 164), (0, 131, 146),
                       (0, 60, 148), (0, 30, 76)], 20)
        m.tube(grip, 13, 'd49339', BRASS, 10)
        m.tube(grip[6:15], 14, WALNUT, WOOD, 10)
        for k in (6, 14):
            m.ring(grip[k], 14, 2, GOLD, BRASS, 10, 5, orient(grip[k-1]-grip[k+1]))
        for y in (41, 169):
            m.oval((0, y, 81), (24, 23, 12), BRONZE, BRASS)
            rivet(m, (0, y, 92), 7)
    # The surface domes over the rim. Bursts of foam follow the liquid
    # instead of a uniform ring of bubbles.
    rng = np.random.default_rng(42)
    def froth(p, a, y):
        curl = np.sin(a*7+.06*y)*2+np.cos(11*a+.01*y)*1.3
        return p+xyz(curl*np.sin(a), curl, curl*np.cos(a))*smooth(1, 51, np.hypot(p[..., 0], p[..., 2]))[..., None]
    m.lathe([(184, 74), (193, 84), (201, 88), (208, 87), (216, 79), (222, 66),
             (228, 48), (230, 29), (229, 8), (230, 0)], 'fff4ca', FOAM, 58, warp=froth)
    for i in range(152):
        a = i*2.39996
        r = 83*np.sqrt(rng.random())
        y = 201+26*np.sqrt(1-(r/84)**2)
        rad = rng.uniform(4, 17) if i < 38 else rng.uniform(1, 7)
        m.oval((r*sin(a), y, r*cos(a)), rad * np.array([1., .83, 1.]),
               tint('fff5d5', rng.uniform(.91, 1.07)), FOAM, 8 if i < 38 else 6, 5 if i < 38 else 3)
    for i, a in enumerate((-151, -120, -116, -64, -47, -38, -34, -26, 22, 30, 84, 138)):
        h = [12, 21, 42, 9, 13, 37, 68, 23, 18, 30, 11, 33][i]
        with m.at(basis=ry(a)):
            r = 9+3*sin(i)
            m.tube([(0, 206, 80), (1, 190, 86), (1, 181-h*.42, 86),
                    (2, 181-h, 83-h*.06)], [r*1.52, r, r*.73, r*.53], IVORY, FOAM, 8)
            m.oval((2, 181-h, 83-h*.06), (r*.64, r*.95, r*.71), IVORY, FOAM, 8, 5)
    for i in range(62):
        y = rng.uniform(40, 167)
        with m.at(basis=ry(rng.uniform(-180, 180))):
            m.oval((0, y, np.interp(y, *zip(*profile))+1.), rng.uniform(.75, 2.25),
                   'ffc765', HONEY, 6, 3)


def chair(m):
    # Local -Z looks at the table. The sitter's hips line up with the pad centre.
    for x in SIDES:
        with m.at(basis=np.diag([x, 1, 1])):
            for z in SIDES:
                end = np.array([238, 0, 219*z])
                with m.at(end, orient(np.array([-35, 410, -z*25]))):
                    m.lathe([(0, 33), (25, 36), (40, 33), (49, 24), (72, 20),
                             (198, 29), (237, 34), (248, 24), (263, 29),
                             (298, 26), (320, 32), (374, 32), (422, 36)], OAK, WOOD, 8)
                    strip(m, (0, 24, 0), 37, 15)
            m.bar((224, 172, -210), (224, 172, 210), 32, WALNUT, WOOD, 5)
            m.box((210, 377, 0), (41, 79, 421), WALNUT, WOOD, 6)
            m.bar((221, 404, 199), (238, 998, 305), (60, 61), OAK, WOOD, 6)
            m.oval((238, 996, 305), (42, 58, 42), PINE, WOOD)
            strip(m, (238, 961, 300), 41, 15)
            m.bar((84, 457, 206), (116, 868, 280), (47, 21), WALNUT, WOOD, 4)
    for s in SIDES:
        m.box((0, 379, 201*s), (423, 83, 41), OAK, WOOD, 6)
        for x in SIDES:
            rivet(m, (175*x, 382, 223*s), 10, BRONZE)
    m.box((0, 140, 0), (471, 42, 40), WALNUT, WOOD, 6)
    m.box((0, 425, 0), (551, 62, 525), OAK, WOOD, 11)
    m.box((0, 461, -6), (514, 51, 446), '68202a', VELVET, 23, cuts=5, top_cuts=(7, 6))
    with m.at((0, 815, 273), rx(10)):
        m.box(O, (499, 89, 46), OAK, WOOD, 9)
        m.box((0, 83, 0), (540, 96, 63), WALNUT, WOOD, 12)
        m.box((0, 137, 0), (554, 20, 72), OAK, WOOD, 6)
        for s in SIDES:
            m.box((0, 81, s*31), (368, 61, 8), '66202a', PAINT, 3)
            for x in SIDES:
                m.box((x*129, 83, s*36), (27, 27, 6), BRONZE, BRASS, 2, rz(45))
            with m.at((0, 80, s*29), ry(90*(1-s))):
                medallion(m, O, 57)
                hart(m, (0, 0, 9), .404)


def table(m):
    # A planked top with a continuous turned edge, decorated metal skirt and central pedestal.
    m.lathe([(0, 203), (35, 231), (65, 216), (81, 172), (119, 147), (164, 145),
             (184, 126), (210, 97), (278, 120), (339, 133), (390, 105),
             (424, 82), (448, 95), (499, 91), (542, 123), (563, 135),
             (608, 183), (650, 256), (719, 304)], OAK, WOOD)
    for y, r in [(136, 146), (176, 138), (441, 95), (555, 132)]:
        m.ring((0, y, 0), r, 10, BRONZE, BRASS)
    for a in range(4):
        with m.at(basis=ry(90*a+45)):
            m.bar((0, 156, 100), (0, 36, 506), (110, 67), OAK, WOOD, 11)
            m.box((0, 24, 481), (123, 49, 140), DARK, WOOD, 11)
            m.bar((0, 404, 79), (0, 675, 487), (70, 75), WALNUT, WOOD, 6)
    m.lathe([(686, 0), (686, 728), (661, 735), (661, 762), (709, 765),
             (716, 806), (735, 820), (778, 820), (788, 812), (788, 788),
             (775, 782), (775, 0)], WALNUT, WOOD, 64)
    for h, r in [(696, 764), (740, 819)]:
        strip(m, (0, h, 0), r+1, 15, BRONZE, BRASS, 64)
    for i in range(32):
        with m.at(basis=ry(i*360/32)):
            rivet(m, (0, 740, 821), 9)
    # Cut the planks to a round footprint. A narrow shadow gap follows each joint.
    for i in range(9):
        x = np.linspace(-795+i*177+1, -795+(i+1)*177-2, 8)
        reach = np.sqrt(799**2-x*x)
        z = np.linspace(-1, 1, 24)[:, None]*reach[None,:]
        m.grid(xyz(x, 788, z), tint('9b5934', .94+.072*cos(i*7)), WOOD,
               flip=True, uv=(x+i*140, z))
    m.ring((0, 789, 0), 786, 4, GOLD, BRASS, 64)
    # Candle plate, a tall taper and two melted stubs.
    m.lathe([(789, 0), (789, 192), (812, 207), (817, 202), (796, 175), (796, 0)],
            BRONZE, BRASS, 32)
    for x, z, h, r, base in [(0, -47, 179, 32, 132), (-91, 44, 136, 41, 0), (68, 76, 80, 46, 0)]:
        with m.at((x, 797, z)):
            candle(m, h, r, base)


def bottle(m, color, size=1., shape=0):
    with m.at(basis=np.eye(3)*size):
        r, h = [(48, 170), (65, 98), (44, 220)][shape]
        m.lathe([(0, 0), (0, r-6), (7, r), (h*.4, r+4), (h, r),
                 (h+22, r-7), (h+47, 21), (h+56, 16), (h+119, 15),
                 (h+121, 21), (h+134, 20), (h+136, 0)], color, ENAMEL, 14)
        strip(m, (0, h+136, 0), 16, 20, 'a37242', EARTH, 10)
        m.lathe([(h+146, 16), (h+147, 0)], 'a37242', EARTH, 10)
        strip(m, (0, h+69, 0), 17, 15, COPPER, BRASS, 14)
        z = r+3
        m.oval((0, h*.61, z), (27, 38, 6), 'e5bc7b', PAINT, 10, 4)
        m.oval((0, h*.60, z+5), (18, 19, 3), WINE, WAX, 10, 4)


def bowl(m, dye):
    m.lathe([(0, 0), (0, 68), (13, 69), (16, 58), (19, 87), (32, 113),
             (75, 141), (83, 142), (88, 136), (77, 132), (41, 98), (23, 0)],
            dye, GLAZE, 22)
    strip(m, (0, 74, 0), 142, 8, HORN, PAINT, 22)
    m.lathe([(67, 126), (68, 0)], '763b1b', ENAMEL, 20)
    for i in range(18):
        x, z = cos(i*2.39), sin(i*2.39)
        r = 109*np.sqrt(i/18)
        m.oval((r*x, 69, r*z), (13, 5, 9), ['c3581f', '48512c', 'f7d384'][i % 3],
               FRUIT, 7, 4, ry(64*i))


def supper(m):
    # Tabletop centre in millimetres. Leave two places clear for hands.
    with m.at((432, 788, 0), ry(17)):
        bowl(m, BLUE)
        m.oval((87, 28, 163), (36, 16, 49), WALNUT, WOOD)
        m.bar((86, 27, 172), (-128, 12, 208), 17, OAK, WOOD, 5)
    with m.at((-410, 788, 41), ry(-21)):
        m.box((0, 13, 0), (305, 26, 429), PINE, WOOD, 10)
        for i in range(3):
            with m.at((-13+22*i, 25, i*87-117), ry(7-i*6)):
                m.oval((0, 19, 0), (106, 49, 51), 'd48835', LOAF, 18)
                for x in (-48, 0, 48):
                    m.oval((x, 62-4*abs(x/48), 0), (9, 6, 25), 'efd797', LOAF, 10, 4, ry(27))
        for x in (-69, 33):
            m.oval((x, 63, 117), (52, 48, 49), 'b42b18', FRUIT)
            m.tube([(x, 106, 118), (x+5, 122, 114)], 4, OAK, WOOD)
    with m.at((-194, 788, -261), ry(-21)):
        bottle(m, '3b5322', .91, 1)


def game(m):
    # Inlaid board, two colours of draughts and a spill of coins.
    with m.at((0, 788, 448), ry(-8)):
        m.box((0, 12, 0), (414, 24, 414), OAK, WOOD, 9)
        for i in range(8):
            for j in range(8):
                x, z = (i-3.5)*47, (j-3.5)*47
                dark = (i+j) % 2
                m.box((x, 24, z), (47, 3, 47), DARK if dark else HORN, WOOD)
                if dark and ((i < 2 and j != 3) or i >= 7 or (i, j) in [(2, 1), (3, 4), (4, 7), (5, 2), (6, 5)]):
                    with m.at((x, 26, z)):
                        m.lathe([(0, 18), (4, 20), (12, 20), (15, 17), (15, 0)],
                                WINE if i < 4 else IVORY, ENAMEL, 10)
                        m.ring((0, 15, 0), 13, 1.8, BRONZE, BRASS, 10, 4)
    for i in range(7):
        with m.at((392+cos(i*2.4)*i*9, 788+4*max(0, 3-i), 105+sin(i*2.4)*i*18)):
            m.lathe([(1, 21), (4, 21), (5, 0)], GOLD, BRASS, 12)
            m.ring((0, 5, 0), 16, 1.5, BRONZE, BRASS, 12, 4)
    with m.at((-329, 788, -68)):
        bottle(m, '592227', .82, 0)


def chandelier(m):
    # Pivot at the centre of the wheel. The chain extends into the ceiling.
    for y, r, h, color in [(0, 505, 89, IRON), (41, 514, 14, BRONZE), (-45, 514, 13, BRONZE)]:
        m.lathe([(y-h/2, r-42), (y-h/2, r), (y+h/2, r), (y+h/2, r-42),
                 (y-h/2, r-42)], color, METAL if color == IRON else BRASS, 32)
    for j in range(8):
        with m.at(basis=ry(j*45)):
            m.tube([(0, -31, 501), (0, -81, 564), (0, -68, 611),
                    (0, 22, 636), (0, 64, 632)], 14, IRON, METAL, 7)
            m.oval((0, 56, 632), (82, 16, 82), GOLD, BRASS, 12, 5)
            with m.at((0, 64, 632)):
                candle(m, 148, 42)
            rivet(m, (0, 0, 508), 24)
            if j % 2:
                m.tube([(0, 17, 485), (0, 770, 0)], 11, BRONZE, BRASS)
            else:
                m.bar((0, 20, 485), (0, 12, 0), 33, IRON, METAL, 4)
                m.tube([(0, 32, 391), (0, 139, 253), (0, 178, 53)], 9, GOLD, BRASS)
    m.lathe([(-208, 0), (-142, 54), (-103, 53), (-62, 33), (-48, 91), (35, 91),
             (69, 51), (158, 28), (718, 19), (787, 44), (797, 0)], BRONZE, BRASS, 14)
    m.lathe([(160, 82), (180, 51), (191, 51), (191, 0)], BRONZE, BRASS, 8)
    for i in range(10):
        m.ring((0, 823+i*69, 0), (29, 1, 51), 8, IRON, METAL, 12, 5, ry(i*90) @ rx(90))


def cabinet(m, x, span, top=900):
    # A recessed panel with clipped corners and octagonal brass pins.
    with m.at((x, 0, 0)):
        m.box((0, .54*top, 0), (span, top*.92, 75), WALNUT, WOOD, 8, cuts=7)
        m.box((0, .548*top, 41), (span-128, .664*top, 17), MAHOGANY, WOOD, 6, cuts=9)
        for s in SIDES:
            edge = s*(span*.5-54)
            m.box((edge, .54*top, 40), (35, .76*top, 42), PINE, WOOD, 7)
            m.box((0, (.54+.37*s)*top, 40), (span-55, 39, 42), OAK, WOOD, 8)
            for y in (.202*top, .88*top):
                rivet(m, (edge, y, 61), 15)
            m.bar((edge*.91, .54*top, 49), (0, .85*top, 49), 26, BRONZE, BRASS, 4)
            m.bar((edge*.91, .54*top, 49), (0, .23*top, 49), 26, BRONZE, BRASS, 4)
        medallion(m, (0, top*.54, 60), 113)
        hart(m, (0, top*.54, 78), 1.03)


def bar(m):
    """Origin below the worktop centre, positive Z toward guests."""
    m.box((0, 487, 0), (6140, 915, 893), WALNUT, WOOD, 9, cuts=14)
    for i in range(-3, 4):
        with m.at((0, 0, 434)):
            cabinet(m, i*865, 865, 938)
    for x in SIDES:
        with m.at((x*3026, 0, -1234)):
            m.box((0, 457, 0), (158, 900, 3220), WALNUT, WOOD, 8)
            m.box((0, 911, 0), (236, 78, 3220), OAK, WOOD, 11)
            for z in range(-2, 2):
                with m.at((x*73, 0, z*747+275), ry(x*90)):
                    cabinet(m, 0, 747, 889)
    for y, w, h, color in [(87, 1040, 106, DARK), (151, 1054, 33, BRONZE),
                            (889, 1046, 75, OAK), (946, 1070, 55, DARK)]:
        m.box((0, y, 0), (6280, h, w), color, WOOD, 9, cuts=12)
    # Waxed walnut cap. Upper face exactly 1.04 m for the serving animation.
    for i in range(-2, 3):
        m.box((0, 1002, i*222), (6370, 76, 222), tint('9b5430', 1.04+.093*sin(i*3.47)),
              WOOD, 6, cuts=22, top_cuts=(47, 4))
    m.box((0, 994, 556), (6330, 19, 10), BRONZE, BRASS, 4)
    for i in range(-6, 7):
        rivet(m, (i*510, 994, 563), 9)
    m.tube([(-2881, 263, 504), (-2859, 260, 657), (-2812, 258, 688),
            (2812, 258, 688), (2859, 260, 657), (2881, 263, 504)],
           31, BRONZE, BRASS, 12)
    for x in [-1770, -878, 0, 878, 1770]:
        m.bar((x, 116, 491), (x, 243, 686), 44, IRON, METAL, 7)
        m.ring((x, 258, 688), 33, 6, GOLD, BRASS, 12, 5, rz(90))
    for i in range(4):
        with m.at(((i-1.5)*720, 1040, 334)):
            m.lathe([(0, 126), (5, 126), (6, 0)], '51261b', LEATHER, 36)
            for r in (103, 119):
                m.ring((0, 6, 0), r, 2, GOLD, BRASS, 36, 4)
            with m.at((0, 6, 0), rx(-90) @ np.diag([1., 1., .07])):
                hart(m, O, .655, BRONZE)
    for x in SIDES:
        with m.at((x*2130, 1040, 126)):
            candle(m, 235, 42, 209)
        with m.at((x*2330, 1040, 237)):
            candle(m, 161, 52)
        with m.at((x*2727, 1040, -111)):
            bottle(m, GREEN, 1.25, 2)
        with m.at((x*2571, 1040, -172)):
            bottle(m, '832516', 1.13, 1)
    # A palm-sized brass bell with a striker.
    with m.at((-1684, 1040, 314)):
        m.lathe([(0, 79), (14, 88), (24, 89), (28, 42),
                 (36, 82), (76, 71), (92, 53), (102, 27),
                 (102, 6), (131, 6), (131, 26), (139, 24), (141, 0)], GOLD, BRASS, 24)


def shelves(m):
    """Tap wall against the rear of the inn. A gilt sun and hart behind the keeper."""
    rng = np.random.default_rng(116)
    m.box((0, 1491, 46), (5980, 2861, 131), DARK, WOOD, cuts=12)
    m.box((0, 538, 302), (5886, 1050, 583), WALNUT, WOOD, 5)
    m.box((0, 1057, 372), (6028, 84, 750), OAK, WOOD, 10, cuts=10)
    for x in range(-2, 3):
        m.box((1150*x, 536, 593), (1098, 889, 42), MAHOGANY, WOOD, 8)
        m.ring((1150*x, 717, 665), 61, 8, BRONZE, BRASS, 14, 5, rx(90))
        rivet(m, (1150*x, 772, 640), 34)
    for h, dx, dy, dz, col in [(2835, 5970, 104, 461, OAK), (2900, 6030, 34, 500, BRONZE),
                               (2953, 6130, 80, 532, WALNUT)]:
        m.box((0, h, dz*.5), (dx, dy, dz), col, WOOD, 8, cuts=12)
    for side in SIDES:
        with m.at(basis=np.diag([side, 1, 1])):
            for x in (688, 2155, 2902):
                m.box((x, 1936, 255), (83, 1711, 284), OAK, WOOD, 7)
                for y in (1150, 2744):
                    m.box((x, y, 391), (158, 95, 140), WALNUT, WOOD, 8)
                    rivet(m, (x, y, 461), 23)
            # Split the backdrop into dark velvet panels edged in brass.
            for x, w in [(1443, 1405), (2530, 715)]:
                m.box((x, 1930, 125), (w, 1640, 21), '3c1b19', VELVET)
            for x in [1064, 1762]:
                with m.at((x, 1482, 118), rx(90)):
                    cask(m, .898, True)
                for d in SIDES:
                    m.box((x+d*222, 1172, 438), (148, 143, 627), WALNUT, WOOD, 7, rz(d*28))
            choices = ['174339', '726124', '772e24', '173448', '985121', '8a2548']
            for row, y in enumerate((1099, 1522, 1939, 2374)):
                for x0, count in ([(2545, 4)] if row < 2 else [(2545, 4), (1435, 8)]):
                    if row:
                        m.box((x0, y-24, 288), (count*161+71, 48, 402), OAK, WOOD, 6)
                        m.box((x0, y-24, 491), (count*161+63, 12, 9), BRONZE, BRASS)
                    for i in range(count):
                        if rng.random() < .17:
                            continue
                        x = x0+(i-(count-1)*.5)*161+rng.uniform(-7, 7)
                        with m.at((x, y, rng.uniform(218, 384)), ry(rng.uniform(-30, 30))):
                            if row == 1 and i % 2:
                                for j in range(3):
                                    with m.at((0, 19*j, 0), np.eye(3)*.51):
                                        bowl(m, 'e2c89d')
                            else:
                                bottle(m, str(rng.choice(choices)), rng.uniform(.73, 1.06), int(rng.integers(3)))
            for x in (734, 2827):
                m.box((x, 2210, 461), (53, 61, 156), BRONZE, BRASS, 7)
                m.oval((x, 2248, 553), (95, 22, 95), BRONZE, BRASS)
                with m.at((x, 2261, 553)):
                    candle(m, 218, 58)
    with m.at((0, 2364, 384)):
        medallion(m, O, 542, '173734')
        for i in range(32):
            with m.at(basis=rz(i*11.25)):
                m.box((0, 403, 17), (8, 63 if i % 2 else 97, 8), GOLD, BRASS)
        m.ring((0, 0, 18), 344, 6, GOLD, BRASS, 48, 6, rx(90))
        hart(m, (0, -56, 32), 3.27)
    # A row of cups hung by their handles.
    for i in range(-2, 3):
        with m.at((i*202, 1804, 235)):
            m.bar((0, 0, -155), (0, 0, 176), 20, IRON, METAL)
            with m.at((41, -96, 116), rz(151)):
                m.lathe([(0, 0), (0, 55), (12, 57), (128, 69),
                         (132, 64), (15, 41), (15, 0)], HORN, GLAZE, 12)
                m.ring((-65, 69, 0), 41, 10, HORN, GLAZE, 10, 5)
                strip(m, (0, 110, 0), 68, 12, GREEN, PAINT, 12)
    m.box((0, 1547, 256), (1224, 50, 372), PINE, WOOD, 6)
    for x in range(-2, 3):
        with m.at((x*217, 1101, 354)):
            bottle(m, '681c2b' if x % 2 else GREEN, .96, x % 3)
