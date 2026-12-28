"""The Amber Hart. The front entrance looks along +Z and the mill is behind us."""
from math import sin, cos, pi
import numpy as np
from mesh import (X, Y, Z, O, SIDES, WOOL, VELVET, BRASS, METAL, WOOD, PAINT, ROPE, LEAF,
                  EARTH, GLAZE, LAMP, DAMASK, xyz, rx, ry, rz, orient, bezier, tint)
from craft import (GOLD, BRONZE, COPPER, GREEN, WINE, BLUE, IVORY, HORN, IRON, STEEL, SOOT,
                   OAK, WALNUT, DARK, PINE, MAHOGANY, STONE, SLATE, GLASS, PLASTER,
                   EMBER, RUG, strip, rivet, medallion, hart, lantern, candle, cask)

MORTAR, DRESSED, CREAM, TILE = '453c37', '857567', 'dbc298', '343d51'


def window(m, position, interior):
    """Tracery catches the cool sky indoors and candle glow outdoors."""
    with m.at(position):
        m.box(O, (1377, 1671, 54), DARK, WOOD, 5)
        for s in SIDES:
            x = s*291
            with m.at((x, 0, 40)):
                m.box(O, (523, 1410, 31), '618092' if interior else 'ffaf56', GLASS)
                for i in range(-2, 3):
                    m.box((0, i*263, 21), (158, 158, 11),
                          ('c69b58' if i == 0 else '375b74') if interior else 'ffdd83', GLASS, 0, rz(45))
                # Clip the diagonal leading at the edges of each pane.
                for j in range(-3, 4):
                    for direction in SIDES:
                        lo = max(-247, -705-j*263)
                        hi = min(247, 705-j*263)
                        m.bar((direction*lo, lo+j*263, 27), (direction*hi, hi+j*263, 27), 15, IRON, METAL)
            m.box((s*625, 0, 81), (128, 1747, 145), WALNUT, WOOD, 9)
            m.box((0, s*797, 97), (1588, 151, 196), OAK, WOOD, 11)
            m.box((0, s*749, 198), (1504, 33, 18), PINE, WOOD)
            for x1 in SIDES:
                rivet(m, (x1*642, s*819, 196), 26, BRONZE)
        m.box((0, 0, 89), (58, 1487, 85), WALNUT, WOOD, 4)
        m.box((0, 0, 116), (1228, 58, 86), OAK, WOOD, 4)
        medallion(m, (0, 0, 154), 86, GREEN)
        hart(m, (0, 0, 166), .72)
        if not interior:
            for side in SIDES:
                with m.at((side*989, 0, 47)):
                    for j in range(-1, 2):
                        m.box((j*167, 0, 0), (164, 1512, 56), GREEN, PAINT, 7)
                    for h in (-535, 535):
                        m.box((0, h, 43), (548, 81, 41), IRON, METAL, 4)
                        for s in SIDES:
                            rivet(m, (s*178, h, 63), 17, BRONZE)
                    m.box((0, 0, 43), (310, 310, 18), BRONZE, BRASS, 4, rz(45))
                    m.box((0, 0, 56), (250, 250, 25), DARK, WOOD, 4, rz(45))
                    hart(m, (0, 0, 67), 1.14)


def brickwork(m, center, span, rows, width, height, depth, dye=DRESSED, seed=5):
    """Mortared courses with staggered vertical joints and chipped edges."""
    rng = np.random.default_rng(seed)
    with m.at(center):
        m.box((0, height*rows*.5, -depth*.16), (span, height*rows, depth), MORTAR, STONE)
        for i in range(rows):
            x = -span*.5
            while x < span*.5-5:
                length = width*rng.uniform(.78, 1.21)
                if i % 2 and x == -span*.5:
                    length *= .53
                if x+length > span*.5-width*.31:
                    length = span*.5-x
                m.box((x+length*.5, (i+.5)*height, rng.uniform(-5., 5.)),
                      (length-4, height-4, depth), tint(dye, rng.uniform(.75, 1.16)), STONE,
                      min(19, depth*.14), rz(rng.uniform(-.6, .6)))
                x += length


def door(m):
    """One leaf. The hinge is the origin. Both sides are finished."""
    m.box((690, 1435, 0), (1375, 2840, 113), DARK, WOOD)
    for i in range(8):
        x = 89+171*i
        m.box((x, 1435, 0), (168, 2836, 125), tint(OAK, .9+.09*cos(i*4.8)), WOOD, 7, cuts=7)
    for sign in SIDES:
        with m.at(basis=np.diag([1., 1., sign])):
            for y in (335, 1177, 2461):
                m.box((522, y, 81), (1125, 116, 46), IRON, METAL, 8)
                for x in (93, 351, 612, 878):
                    rivet(m, (x, y, 110), 23, BRONZE)
                m.box((1060, y, 88), (147, 147, 43), IRON, METAL, 8, rz(45))
                rivet(m, (1065, y, 119), 38)
            for x in (43, 1326):
                m.box((x, 1432, 72), (80, 2827, 38), WALNUT, WOOD, 4)
            medallion(m, (746, 1831, 90), 382)
            hart(m, (742, 1817, 102), 3.04)
            m.oval((1176, 1179, 144), (62, 61, 70), GOLD, BRASS)
            m.ring((1176, 1061, 183), (83, 1, 133), 22, BRONZE, BRASS, 22, 7, rx(90))


def front(m):
    # The long wall is interrupted by the real walk-through doorway.
    for sign in SIDES:
        with m.at(basis=np.diag([sign, 1, 1])):
            m.box((4581, 2163, 4782), (6370, 4370, 252), CREAM, PLASTER, cuts=8)
            brickwork(m, (4650, -334, 4895), 6310, 4, 587, 230, 159)
            m.box((4588, 646, 4920), (6358, 156, 196), DARK, WOOD, 8)
            for x in (1500, 4550, 7640):
                m.box((x, 2180, 4977), (221, 4210, 233), DARK, WOOD, 13, cuts=8)
                m.box((x, 366, 4977), (321, 675, 298), DRESSED, STONE, 16)
                m.box((x, 678, 4977), (346, 91, 312), BRONZE, BRASS, 9)
            for x in (3024, 6086):
                window(m, (x, 1820, 4911), False)
                for s in SIDES:
                    m.bar((x+s*1337, 3912, 4925), (x+s*383, 2883, 4925), 148, WALNUT, WOOD, 6)
            # Lit brackets flanking the doorway.
            m.bar((1540, 2986, 4989), (1540, 2986, 5611), 93, DARK, WOOD, 8)
            m.bar((1540, 2670, 5017), (1540, 2986, 5422), 79, OAK, WOOD, 7)
            lantern(m, (1540, 2536, 5553), 1.81)
    m.box((0, 3624, 4782), (2920, 1539, 252), CREAM, PLASTER, cuts=5)
    for y in (2905, 3936):
        m.box((0, y, 4924), (15757, 178, 222), DARK, WOOD, 8, cuts=14)
    # Sign above the lintel and a pair of projecting signs visible down the street.
    m.box((0, 3425, 5100), (4410, 956, 149), OAK, WOOD, 18)
    m.box((0, 3425, 5180), (4298, 854, 55), '0e332e', PAINT, 17)
    for side in SIDES:
        m.box((0, 3425+side*386, 5212), (4243, 24, 22), GOLD, BRASS)
        m.box((side*2110, 3425, 5212), (24, 784, 22), GOLD, BRASS)
        medallion(m, (side*1761, 3425, 5227), 293)
        hart(m, (side*1761, 3425, 5244), 2.45)
        with m.at((side*4545, 0, 4935)):
            m.box((0, 3595, 915), (173, 135, 2070), WALNUT, WOOD, 7)
            m.bar((0, 2861, 41), (0, 3566, 938), 101, OAK, WOOD, 4)
            for z in (717, 1720):
                m.tube([(0, 3080, z), (0, 3590, z)], 16, BRONZE, BRASS)
            m.box((0, 2622, 1214), (85, 1040, 1254), DARK, WOOD, 12)
            for s in SIDES:
                with m.at((s*42, 2630, 1214), ry(s*90)):
                    m.box(O, (1160, 933, 26), GREEN, PAINT, 4)
                    medallion(m, (0, 114, 28), 316)
                    hart(m, (0, 114, 42), 2.8)
                    for dx in SIDES:
                        for dy in SIDES:
                            rivet(m, (dx*532, dy*405, 15), 24)


def facade(m):
    front(m)
    for side in SIDES:
        with m.at((side*7700, 0, 0), ry(side*90)):
            m.box((0, 2180, 0), (9530, 4400, 267), CREAM, PLASTER, cuts=10)
            brickwork(m, (0, -320, 104), 9662, 4, 604, 230, 193)
            for z in (-2240, 2240):
                window(m, (z, 1862, 136), False)
            for z in (-4274, -800, 800, 4274):
                m.box((z, 2039, 152), (182, 4310, 203), DARK, WOOD, 7)
            for y in (667, 3180, 4168):
                m.box((0, y, 161), (9992, 184, 197), DARK, WOOD, 7)
            # Follow the slope exactly so the plaster stays below the roof tiles.
            gable = np.array([[[-4980, 4190, 111], [4980, 4190, 111]],
                              [[-1, 7620, 111], [1, 7620, 111]]])
            m.grid(gable, CREAM, PLASTER)
            for j in range(-3, 4):
                h = 3518-abs(j)*949
                m.box((j*1317, 4280+h*.5, 111), (186, h, 231), DARK, WOOD, 5)
            for s in SIDES:
                m.bar((s*5142, 4196, 143), (0, 7775, 143), 239, DARK, WOOD, 11)
                m.bar((s*3761, 4381, 143), (s*1393, 5586, 143), 161, WALNUT, WOOD, 6)
            medallion(m, (0, 5580, 236), 538)
            hart(m, (0, 5580, 243), 4.18)
    with m.at((0, 0, -4782), ry(180)):
        m.box((0, 2140, 0), (15552, 4600, 263), CREAM, PLASTER)
        brickwork(m, (0, -366, 122), 15640, 4, 662, 245, 163)
        for x in (-6100, -2140, 2140, 6100):
            window(m, (x, 1790, 147), False)
        for x in (-7543, -4415, 0, 4415, 7543):
            m.box((x, 2170, 141), (196, 4461, 177), DARK, WOOD)
        for y in (680, 3210, 4146):
            m.box((0, y, 141), (15600, 180, 191), DARK, WOOD)
    # Shingles follow the ridge and overlap the darker roof decking.
    rng = np.random.default_rng(311)
    for side in SIDES:
        with m.at((0, 7720, 0), np.diag([1., 1., side]) @ rx(34.85)):
            m.box((0, -108, 3340), (16463, 206, 6680), WALNUT, WOOD)
            for j in range(17):
                for i in range(29):
                    x = (i-14)*561+(j % 2)*132
                    m.box((x, 28, 223+j*389), (559, 75, 467), tint(TILE, rng.uniform(.79, 1.28)),
                          SLATE, 0, rx(.057*180/pi))
            for x in SIDES:
                m.box((x*8262, 18, 3350), (179, 259, 6880), DARK, WOOD, 11)
                m.box((x*8276, 141, 3350), (214, 51, 6890), BRONZE, BRASS, 7)
            m.box((0, -91, 6700), (16764, 283, 179), WALNUT, WOOD, 8)
    m.box((0, 7777, 0), (16997, 245, 310), DARK, WOOD, 28)
    with m.at((-7030, 0, 0)):
        m.box((0, 7626, 0), (1390, 2520, 1260), DRESSED, STONE, 19)
        for y in (7900, 8645, 8820):
            m.box((0, y, 0), (1547, 130, 1497), MORTAR, STONE, 14)
        for s in SIDES:
            with m.at((s*321, 8839, 0)):
                m.lathe([(0, 299), (424, 183), (532, 213), (564, 203), (564, 135),
                         (543, 127)], '9b482b', EARTH, 12)


def runner(m, x, z, width, length, dye):
    """Woven wool, with a calf-coloured border inlaid in the pile."""
    with m.at((x, 6, z)):
        m.box(O, (width, 12, length), dye, RUG, 4, top_cuts=(12, 8))
        for s in SIDES:
            for d, w, color in [(55, 33, HORN), (122, 70, DARK), (195, 21, GOLD)]:
                m.box((s*(width*.5-d), 7, 0), (w, 2, length-2*d), color, WOOL)
                m.box((0, 7, s*(length*.5-d)), (width-2*d+w, 2, w), color, WOOL)
            for i in np.arange(245, length-193, 139):
                m.box((s*(width*.5-122), 9, i-length*.5), (37, 2, 37), HORN, WOOL, 0, ry(45))
            for i in np.arange(220, width-175, 139):
                m.box((i-width*.5, 9, s*(length*.5-122)), (37, 2, 37), HORN, WOOL, 0, ry(45))
            for i in np.arange(34, width-11, 37):
                m.box((i-width*.5, -2, s*(length*.5+19)), (24, 4, 56), HORN, ROPE)
        if length > 3500:
            for dz in (-1261, 0, 1261):
                for i, size in enumerate((850, 782, 638, 581, 433, 380)):
                    m.box((0, 7+i, dz), (size, 1, size), HORN if not i % 2 else WINE,
                          WOOL if not i % 2 else RUG, 0, ry(45))
                with m.at((0, 12, dz), rx(-90) @ np.diag([1., 1., .06])):
                    hart(m, O, 1.65, HORN)


def panel(m, span):
    # Tongue-and-groove wainscot below limewashed plaster.
    m.box((0, 2361, 0), (span, 3141, 55), 'b48151', PLASTER, cuts=7, top_cuts=(9, 3))
    count = round(span/231)
    w = span/count
    m.box((0, 485, 0), (span, 980, 49), DARK, WOOD)
    for i in range(count):
        color = tint(WALNUT, .96+.14*sin(i*8.01))
        m.box(((i+.5)*w-span*.5, 455, 30), (w-2, 913, 71), color, WOOD, 6, cuts=3)
    for y, h, z, color in [(52, 124, 145, DARK), (855, 154, 119, OAK),
                            (947, 51, 196, WALNUT), (984, 21, 166, PINE), (3257, 133, 170, DARK)]:
        m.box((0, y, z*.36), (span, h, z), color, WOOD, 6, cuts=10)


def hall(m):
    # The origin sits on the floorboards, just above the paving. A short
    # sloping threshold meets the road without needing a step-up controller.
    rng = np.random.default_rng(42)
    m.box((0, -104, 0), (15600, 115, 9680), SOOT, WOOD)
    for j in range(46):
        x = (j-22.5)*336
        z = -4780
        while z < 4750:
            end = z+rng.uniform(1930, 4420)
            if end > 4220:
                end = 4780
            m.box((x, -32, (z+end)*.5), (334, 64, end-z-3), tint('76432a', rng.uniform(.73, 1.18)),
                  WOOD, 5, cuts=4, top_cuts=(11, 2))
            z = end
    m.box((0, -61, 5110), (2830, 83, 831), PINE, WOOD, 7, rx(4.0))
    runner(m, 0, 1710, 2300, 5162, '842533')
    for s in SIDES:
        runner(m, s*4010, 2100, 2810, 2772, '293d40')
        runner(m, s*5260, -2270, 2760, 2710, '582437')
        with m.at((s*4500, 0, 4612), ry(180)):
            panel(m, 6120)
            for dx in (-1470, 1470):
                window(m, (dx, 1960, 54), True)
        with m.at((s*7516, 0, 0), ry(-s*90)):
            panel(m, 9224)
            for dx in (-3087, 3087):
                window(m, (dx, 2010, 47), True)
        m.box((1472*s, 1470, 4660), (194, 2970, 355), WALNUT, WOOD, 11)
    m.box((0, 3462, 4604), (3100, 1074, 86), OAK, WOOD, 7)
    m.box((0, 2883, 4640), (3170, 151, 313), DARK, WOOD, 6)
    with m.at((0, 0, -4615)):
        panel(m, 15160)
    # Beams frame the four seating alcoves and leave the centre aisle clear.
    for side in SIDES:
        for i in (-1, 1):
            for x in (1541, 4510, 7367):
                m.box((x*side, 1973, i*4461), (174, 3983, 201), DARK, WOOD, 8, cuts=7)
            m.box((7350*side, 1994, i*1676), (210, 4057, 194), WALNUT, WOOD, 8)
    # The bar projects far enough for the plinth to hide the bottom of the shelves.
    for x in (-5370, 5370):
        with m.at((x, 0, -4410)):
            banner(m, '792730' if x < 0 else GREEN)
    with m.at((7358, 0, 0), ry(-90)):
        banner(m, '164943')
        for s in SIDES:
            with m.at((s*1120, 0, 421)):
                cask(m, .91, False)
            m.box((s*1120, 1624, 141), (81, 917, 91), OAK, WOOD, 8)
            m.oval((s*1120, 2038, 141), (178, 59, 152), BRONZE, BRASS)
            with m.at((s*1120, 2095, 141)):
                candle(m, 198, 71)


def banner(m, dye):
    m.bar((-975, 3114, 131), (975, 3114, 131), 53, BRONZE, BRASS, 6)
    for i in SIDES:
        m.oval((946*i, 3114, 130), 68, GOLD, BRASS)
    # Scalloped, weighted hanging with stitched edge, fixed at both ends.
    def fabric(x, t, depth):
        y = 3102-(1674+366*(1.-abs(x)/784))*t
        z = 108+52*np.cos(x*.019)*(.64+.36*t)+depth
        return xyz(x, y, z)
    u = np.linspace(-784, 784, 62)
    v = np.linspace(1., 0., 18)[:, None]
    m.grid(fabric(u, v, 0), dye, DAMASK)
    for side in SIDES:
        m.grid(fabric(side*np.array([691, 711, 732]), v, 4), GOLD, WOOL)
    m.grid(fabric(u, np.array([.972, .95])[:, None], 6), GOLD, WOOL)
    # Round oak shield, bronze studs, concentric rims and a gilded charge.
    medallion(m, (0, 2260, 193), 521, '123a35' if dye[0] == '7' else '691c21')
    m.ring((0, 2260, 211), 323, 17, BRONZE, BRASS, 44, 6, rx(90))
    hart(m, (0, 2225, 220), 3.57)


def rafters(m):
    for j in range(26):
        m.box((0, 4030, (j-12.5)*360), (15124, 170, 359), tint(WALNUT, .78+.11*cos(j)),
              WOOD, 5, cuts=14)
    for z in range(-2, 3):
        m.box((0, 3881, 2180*z), (15055, 166, 191), DARK, WOOD, 7)
    for x in [-7311, -4488, -1560, 1560, 4488, 7311]:
        m.box((x, 3741, 0), (249, 253, 9368), WALNUT, WOOD, 14)
        for side in SIDES:
            m.bar((x, 2682, side*4510), (x, 3725, side*2993), 188, DARK, WOOD, 9)
            m.box((x, 3688, side*3070), (273, 168, 186), IRON, METAL, 11)
            for s in SIDES:
                rivet(m, (x+s*139, 3673, side*3050), 35, COPPER, X)
    for z in [-4438, 4438, 0]:
        m.box((0, 3638, z), (15263, 241, 252), OAK, WOOD, 9)
    for side in SIDES:
        for z in [-1712, 1712]:
            m.bar((7385*side, 2476, z), (5921*side, 3775, z), 183, DARK, WOOD, 9)


def mantel(m):
    # An open inglenook with a projecting hearthstone, flue, iron hooks and a pair
    # of carved antlers. The local fire centre is (0, 0, 605).
    m.box((0, 1230, 0), (2972, 2490, 321), SOOT, STONE, 23)
    brickwork(m, (0, 0, 129), 2005, 7, 486, 204, 139, '482820')
    m.box((0, 101, 615), (3380, 179, 1290), DRESSED, STONE, 22)
    m.box((0, 176, 606), (2511, 39, 998), MORTAR, STONE, 16)
    for s in SIDES:
        brickwork(m, (1180*s, 100, 549), 593, 6, 383, 210, 779, seed=10+s)
        m.box((1180*s, 1320, 561), (731, 151, 919), DRESSED, STONE, 15)
        m.box((1180*s, 231, 569), (723, 201, 947), DRESSED, STONE, 25)
        m.box((1237*s, 1028, 942), (103, 425, 51), IRON, METAL, 8)
        m.ring((1237*s, 929, 1000), 102, 14, IRON, METAL, 14, 6, rx(90))
    brickwork(m, (0, 1360, 617), 3012, 2, 568, 206, 689)
    m.box((0, 1790, 601), (3351, 146, 951), DARK, WOOD, 13)
    m.box((0, 1884, 583), (3431, 104, 1093), OAK, WOOD, 13)
    brickwork(m, (0, 1880, 225), 2713, 10, 573, 230, 584, '604f48')
    medallion(m, (0, 2714, 575), 554, DARK)
    for side in SIDES:
        with m.at(basis=np.diag([side, 1, 1])):
            branch = [(26, 2650, 750), (376, 2752, 1050), (1262, 2814, 866), (1180, 3424, 870)]
            m.tube(bezier(branch, 24), np.linspace(76, 3, 25), HORN, EARTH, 12)
            for j, (x, y, z) in enumerate(bezier(branch, 24)[5:21:4]):
                arc = bezier([(x, y, z), (x-140, y+156, z+42), (x-55, y+309+j*39, z-11)])
                m.tube(arc, np.linspace(42, 3, 11), HORN, EARTH, 8)
            for x, z, h in [(1220, 721, 225), (1054, 911, 163), (878, 904, 342)]:
                with m.at((x, 1937, z)):
                    candle(m, h, 73)
    m.oval((0, 2591, 735), (188, 292, 134), HORN, EARTH, 22)
    m.oval((0, 2417, 779), (129, 182, 151), HORN, EARTH)
    for side in SIDES:
        m.oval((side*91, 2598, 847), (46, 61, 24), DARK, EARTH, basis=rz(-17*side))


def hearth(m):
    rng = np.random.default_rng(908)
    for s in SIDES:
        m.box((s*578, 267, 575), (69, 173, 642), IRON, METAL, 8)
        m.box((s*578, 416, 856), (65, 489, 71), IRON, METAL, 7)
        m.oval((s*578, 663, 856), (79, 84, 79), BRONZE, BRASS)
    for i in range(64):
        m.oval((rng.uniform(-650, 650), 228+rng.uniform(-20, 32), rng.uniform(361, 870)),
               (rng.uniform(56, 114), rng.uniform(24, 62), rng.uniform(56, 121)),
               'f65314' if i % 2 else '811813', EMBER, 7, 4)
    for x in range(-2, 3):
        with m.at((x*258, 446, 582), ry(53+x*22) @ rx(x*14) @ rz(90)):
            m.lathe([(-428, 89), (323, 98)], '381511', WOOD, 12)
            for s in SIDES:
                with m.at((0, -52+376*s, 0), rx(90*(s-1))):
                    m.lathe([(0, 90), (1, 0)], OAK, WOOD, 12)
                    for r in (41, 63, 81):
                        m.ring((0, 4, 0), r, 4, '3b1409', EARTH, 10, 4)
            for j in range(4):
                with m.at(basis=ry(j*90)):
                    m.bar((0, -376, 93), (6, 308, 93), 14, 'ea441b', EMBER)
    for y in (286, 479):
        m.box((0, y, 906), (1698, 51, 54), IRON, METAL, 8)
    for x in range(-4, 5):
        m.box((x*192, 357, 949), (22, 355, 33), IRON, METAL, 6)
