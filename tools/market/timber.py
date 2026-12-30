"""Timber framing, joinery, lanterns and the cooper's work in Highhaven."""
from math import tau
import numpy as np
from mesh import (X, Y, Z, O, SIDES, BRASS, METAL, WOOD, ROPE, LAMP, xyz,
                  tint, rx, ry, rz, orient, bezier)

PINE, OAK, WALNUT, EBONY = 'ba7b44', '925634', '613623', '362124'
IRON, STEEL, COPPER, BRONZE, GILT = '373234', '646164', 'af5c2f', 'b07836', 'eab558'
HEMP, CORD = 'bd955c', '8b5a35'


def pin(m, pos, radius=9, color=BRONZE, normal=Z):
    """Peened bolt, with the flat face set just proud of the timber."""
    with m.at(pos, orient(normal)):
        m.lathe([(-1, radius), (radius*.4, radius), (radius*.68, radius*.73),
                 (radius*.68, 0)], color, METAL if color in (IRON, STEEL) else BRASS, 7)


def ring_band(m, y, radius, height, color, kind=METAL, n=32, bevel=4):
    b = min(.38*height, bevel)
    m.lathe([(y-height*.5, radius-2*b), (y-height*.5, radius-b), (y-height*.5+b, radius),
             (y+height*.5-b, radius), (y+height*.5, radius-b), (y+height*.5, radius-2*b)],
            color, kind, n)


def barrel(m, rng):
    # Separate bowed staves with a fine, dark caulk line in each chamfer.
    n = 18
    heights = np.array([-24, 22, 185, 346, 482, 613, 776, 925, 967, 974, 974, 959, 918])[:, None]
    radii = np.array([295, 308, 339, 356, 361, 356, 339, 308, 303, 299, 279, 276, 273])[:, None]
    a = np.array([-.5, -.46, -.37, 0, .37, .46, .5])[None, :]*tau/n
    shade = [.35, .91, 1., 1., 1., .91, .35]
    edge = np.array([9, 2, 0, 0, 0, 2, 9])[None, :]
    for i in range(n):
        rad = radii-edge+rng.uniform(-1, 2)
        start = rng.uniform(-350, 350)
        points = xyz(rad*np.sin(a), heights, rad*np.cos(a))
        points[-5:, :, 1] += rng.uniform(-3, 3)
        with m.at(basis=ry(i*360/n)):
            base = tint('a76236', rng.uniform(.78, 1.16))
            m.grid(points, tint(base, shade), WOOD, uv=(a*342, heights+start))
    # Recessed coopered lid, plus the bung and two cross battens.
    m.lathe([(912, 279), (943, 277), (943, 0)], EBONY, WOOD, n)
    with m.at((0, 946, 0), ry(23)):
        for i in range(-4, 5):
            x = np.linspace(i*60-29, i*60+29, 5)[None, :]
            z = np.sqrt(275**2-x*x)
            p = xyz(x, np.array([[-6], [0], [0], [-6]]), np.array([[1], [1], [-1], [-1]])*z)
            m.grid(p, tint(PINE, rng.uniform(.77, 1.06)), WOOD, uv=(x+i*117, p[..., 2]))
        for side in SIDES:
            m.box((0, 10, 154*side), (402, 25, 50), OAK, WOOD, 5, cuts=4)
            for x in (-165, 165):
                pin(m, (x, 22, 154*side), 8, IRON, Y)
        with m.at((123, 1, 0)):
            ring_band(m, 1, 48, 10, IRON, bevel=2)
            m.lathe([(0, 39), (16, 40), (22, 34), (22, 0)], 'e4ac68', WOOD, 16)

    # Rolled iron hoops, straps and alternately clocked rivets.
    for i, (h, r) in enumerate([(78, 336), (254, 362), (712, 362), (898, 336)]):
        ring_band(m, h, r, 54, IRON, n=36, bevel=7)
        for side in SIDES:
            m.ring((0, h+side*22, 0), r-2, 3.2, STEEL, METAL, 36, 4)
        for j in range(9):
            with m.at(basis=ry(40*j+(i%2)*20)):
                pin(m, (0, h, r-1), 9, BRONZE)
        with m.at((0, h, 0), ry(-20+i*14)):
            m.box((0, 0, r+3), (66, 51, 10), STEEL, METAL, 3)
            for side in SIDES:
                pin(m, (side*19, 0, r+8), 7, IRON)
    with m.at((0, 465, 360), rz(-5)):
        m.ring(O, 53, 8, IRON, METAL, 16, 5, rx(90))
        m.lathe([(0, 45), (24, 43), (30, 39), (30, 0)], '855237', WOOD, 12,
                warp=lambda p, a, h: p @ rx(90).T)
        m.ring((0, 0, 21), 43, 4, COPPER, BRASS, 16, 5, rx(90))


def casks(m):
    rng = np.random.default_rng(116)
    barrel(m, rng)
    with m.at((0, 0, -750), ry(-58)*.81):
        barrel(m, rng)
        # Loose, coiled line. The final length drapes over the back barrel.
        t = np.linspace(0, 1, 91)
        a = -tau*3.75*(1.-t)+1.2
        radius = 155+46*t+12*np.cos(2*a)
        rope = xyz(radius*np.sin(a), 985+118*t, radius*np.cos(a))
        end = bezier([rope[-1], (239, 1100, -83), (332, 1047, -119), (357, 862, -74),
                      (390, 701, -53), (425, 515, -39), (396, 441, -19)], 23)
        m.tube(np.vstack((rope, end[1:])), 16, HEMP, ROPE, 8, cap=True)
        for i in range(3):
            m.ring(end[-2-i], 17, 4, CORD, ROPE, 10, 4)


def lantern(m):
    # Octagonal amber panes, a folded metal roof, pierced vent and suspension loop.
    with m.at(basis=ry(22.5)):
        a = np.linspace(0, tau, 9)[None, :]
        h = np.array([-157, -143, 114, 121])[:, None]
        r = np.array([83, 111, 125, 105])[:, None]
        m.grid(xyz(r*np.sin(a), h, r*np.cos(a)), 'ffbe51', LAMP,
               wrap=True, uv=(a*800/tau, h))
        m.lathe([(-206, 0), (-201, 34), (-178, 52), (-167, 107), (-155, 132),
                 (-131, 135), (-128, 99)], IRON, METAL, 8)
        m.lathe([(95, 116), (95, 146), (118, 148), (128, 161), (137, 161),
                 (143, 146), (205, 62), (240, 53), (248, 33), (250, 0)], IRON, METAL, 8)
        for h, r in [(-155, 132), (-131, 135), (101, 146), (137, 161), (208, 61), (239, 54)]:
            m.ring((0, h, 0), r, 4, 'd89955', BRASS, 8, 5)
        for i in range(8):
            with m.at(basis=ry(45*i)):
                m.bar((0, -141, 114), (0, 115, 129), (15, 17), IRON, METAL, 2)
                m.bar((0, 136, 158), (0, 207, 63), 9, COPPER, BRASS)
                with m.at(basis=ry(22.5)):
                    m.box((0, 224, 52), (19, 18, 5), 'ff992a', LAMP)
                    pin(m, (0, 113, 137), 7, BRONZE)
                    for sign in SIDES:
                        m.tube([(0, -127, 105), (45*sign, -35, 111), (0, 97, 116)],
                               3., BRONZE, BRASS, 4)
    m.oval((0, -205, 0), (23, 35, 23), BRONZE, BRASS)
    m.ring((0, 270, 0), 30, 7, COPPER, BRASS, 14, 6, rx(90))
    m.ring((0, 316, 0), (29, 1, 41), 7, IRON, METAL, 14, 6, ry(90) @ rx(90))


def frame(m, side):
    # Lapped front and rear posts with square iron foot ferrules.
    with m.at((1910*side, 0, 0)):
        for z, h in [(1220, 2883), (-1120, 3328)]:
            m.box((0, h*.5, z), (166, h+100, 161), OAK, WOOD, 10, cuts=14)
            m.box((0, 113, z), (224, 326, 220), IRON, METAL, 13)
            for y in [48, 277]:
                m.box((0, y, z), (237, 36, 234), STEEL, METAL, 6)
                for k in SIDES:
                    pin(m, (0, y, z+116*k), 10, BRONZE, k*Z)
                    pin(m, (118*k, y, z), 10, BRONZE, k*X)
            for y in [1014, h-117]:
                m.box((0, y, z), (191, 76, 182), WALNUT, WOOD, 6)
                m.box((0, y-31, z), (198, 14, 191), BRONZE, BRASS, 3)
                pin(m, (0, y, z+91), 17, IRON)
            for k in range(4):
                # Hemp lashings on the four joints of the frame.
                with m.at((0, h-219+17*k, z), rz(3*side)):
                    m.ring(O, 115, 10, HEMP, ROPE, 8, 6, ry(22.5))
        m.bar((0, 2350, 1220), (-638*side, 2804, 1220), (104, 119), OAK, WOOD, 9, cuts=4)
        m.bar((0, 2476, -1120), (-642*side, 3263, -1120), (102, 109), OAK, WOOD, 9)
        m.bar((0, 3351, -1580), (0, 2680, 1510), (143, 134), WALNUT, WOOD, 9, X, cuts=12)
        for k, h in [(-1, 3189), (1, 2840)]:
            m.bar((0, 2230 if k>0 else 2520, k*1160), (0, h, k*688), 97, OAK, WOOD, 6, X)
        # Curled wrought-iron lamp bracket, anchored below the front brace.
        m.box((0, 2281, 1309), (72, 388, 24), IRON, METAL, 6)
        for h in (2119, 2441):
            pin(m, (0, h, 1322), 13, BRONZE)
        m.bar((0, 2398, 1285), (0, 2398, 1664), (29, 31), IRON, METAL, 5, X)
        scroll = bezier([(0, 2130, 1316), (0, 2190, 1438), (0, 2423, 1400),
                         (0, 2413, 1589), (0, 2285, 1510), (0, 2342, 1480)])
        m.tube(scroll, 12, STEEL, METAL, 7)
        m.oval(scroll[-1], 17, BRONZE, BRASS)
        m.tube([(0, 2398, 1640), (0, 2374, 1640), (0, 2364, 1668),
                (0, 2383, 1684)], 10, IRON, METAL)
        with m.at((0, 2029, 1665)):
            lantern(m)


def nameplate(m):
    # Leave a clear dark field for the project's Cinzel Label3D.
    m.box((0, 552, 1520), (3052, 628, 95), WALNUT, WOOD, 24, cuts=16)
    m.box((0, 552, 1570), (2948, 526, 36), '39211e', WOOD, 12, cuts=16)
    for side in SIDES:
        m.box((0, 552+side*278, 1584), (3029, 51, 49), OAK, WOOD, 12, cuts=12)
        m.box((0, 552+side*245, 1595), (2816, 14, 17), GILT, BRASS, 4)
        m.box((0, 552+side*221, 1590), (2702, 7, 9), BRONZE, BRASS, 2)
        with m.at((side*1422, 552, 1590)):
            m.box((0, 0, 0), (156, 479, 23), WALNUT, WOOD, 7)
            m.box((0, 0, 13), (107, 366, 16), IRON, METAL, 6)
            m.box((0, 0, 29), (128, 128, 21), BRONZE, BRASS, 5, rz(45))
            m.box((0, 0, 42), (105, 105, 13), EBONY, WOOD, 4, rz(45))
            m.ring((0, 0, 50), 43, 6, GILT, BRASS, 16, 5, rx(90))
            pin(m, (0, 0, 50), 32, BRONZE)
            for k in SIDES:
                pin(m, (0, k*148, 21), 15, GILT)
                m.box((0, k*213, 17), (56, 56, 15), BRONZE, BRASS, 5, rz(45))
                m.tube([(-side*160, k*218, 9), (-side*94, k*143, 10),
                        (-side*94, k*100, 10)], 5, BRONZE, BRASS, 5)
        # Quatrefoil heads at each end of the carved rail.
        for k in SIDES:
            m.box((1532*side, 552+k*256, 1573), (68, 96, 42), IRON, METAL, 8)
            pin(m, (1532*side, 552+k*256, 1596), 17, GILT)


def counter(m):
    rng = np.random.default_rng(411)
    for side in SIDES:
        frame(m, side)
    for h, z in [(2779, 1223), (3256, -1120)]:
        m.box((0, h, z), (4388, 143, 142), OAK, WOOD, 12, cuts=16)
        m.box((0, h-52, z+70), (4306, 19, 17), WALNUT, WOOD, 5)
    # Backboards, including a lower kick-board and capping shelf.
    for i in range(10):
        m.box((0, 96+i*236, -1130), (3820, 232, 87),
              tint('81482b', rng.uniform(.72, 1.03)), WOOD, 8, cuts=12)
        for s in SIDES:
            pin(m, (s*1745, 96+i*236, -1085), 10, IRON)
    m.box((0, 2410, -1102), (3968, 143, 149), WALNUT, WOOD, 11, cuts=10)
    m.box((0, 2486, -1120), (4069, 35, 237), OAK, WOOD, 6, cuts=8)
    for x in [-1702, -651, 651, 1702]:
        m.box((x, 1186, -1203), (99, 2317, 69), WALNUT, WOOD, 7, cuts=10)
        for y in [167, 2192]:
            pin(m, (x, y, -1238), 13, BRONZE, -Z)

    # Half-lapped diagonal braces on the back of the stall.
    for side in SIDES:
        for i in range(2):
            a = (side*660, 234+i*944, -1199)
            b = (side*1700, 1178+i*938, -1199)
            if i:
                a, b = (side*1700, a[1], a[2]), (side*660, b[1], b[2])
            m.bar(a, b, (93, 52), OAK, WOOD, 6, cuts=7)
            for x, y, z in [a, b]:
                pin(m, (x, y, z-37), 14, BRONZE, -Z)
    for h in (144, 2250):
        m.box((0, h, -1208), (3560, 93, 51), WALNUT, WOOD, 7, cuts=12)

    # Real boards on all four faces. The five planks on top finish at 1.03 m.
    for i in range(-8, 9):
        x = i*216
        m.box((x, 528, 1440), (213, 864, 112), tint('a0673d', rng.uniform(.8, 1.11)), WOOD, 7, cuts=5)
        m.box((x, 528, 581), (213, 864, 71), tint('75432c', rng.uniform(.86, 1.1)), WOOD, 6)
        for h in (200, 866):
            pin(m, (x, h, 1496), 10, IRON)
    for side in SIDES:
        for i in range(4):
            m.box((1876*side, 518, 705+i*208), (83, 930, 204), OAK, WOOD, 6, cuts=4)
        for z in [574, 1448]:
            m.box((1846*side, 497, z), (173, 1008, 155), WALNUT, WOOD, 9, cuts=6)
            for h in [219, 841]:
                m.box((1846*side, h, z), (185, 87, 173), IRON, METAL, 7)
                pin(m, (1846*side, h, z+87), 17, COPPER)
                pin(m, (1939*side, h, z), 16, COPPER, side*X)
    for y, h, w, depth, dye in [(37, 154, 3964, 1104, WALNUT), (130, 48, 3925, 1081, OAK),
                                (907, 65, 3908, 1091, WALNUT), (952, 31, 3956, 1107, OAK)]:
        m.box((0, y, 1000), (w, h, depth), dye, WOOD, 7, cuts=14)
    for h, z in [(957, 1557), (109, 1551)]:
        m.box((0, h, z), (3906, 13, 14), BRONZE, BRASS, 3)
    nameplate(m)


def worktop(m):
    # Bake the contact shadows of each stall's wares onto its five counter boards.
    for i, brightness in enumerate([.91, 1.04, .98, 1., .94]):
        m.box((0, 996, 542+i*229), (3990, 68, 226), tint('985932', brightness),
              WOOD, 6, cuts=13, top_cuts=(102, 7))
        for s in SIDES:
            pin(m, (s*1812, 1030, 542+i*229), 11, IRON, Y)
