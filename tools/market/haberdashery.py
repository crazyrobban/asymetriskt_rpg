"""The red stall. Keep an open patch of workbench down the middle."""
from math import sin, cos, pi, tau
import numpy as np
from mesh import (X, Y, Z, O, SIDES, LINEN, WOOL, VELVET, BRAID, LEATHER, BRASS, METAL,
                  WOOD, PAINT, ROPE, DAMASK, STITCH, GLAZE, xyz, rx, ry, rz,
                  tint, rgb, bezier)
from timber import OAK, WALNUT, IRON, COPPER, BRONZE, GILT, HEMP, CORD, pin, ring_band, worktop
from clothes import shears, spool, HIDE, DARK, MOSS

INDIGO, AMBER, MADDER, PLUM = '304d74', 'd78122', '9c302a', '69466b'
TEAL, IVORY, JADE, ROSE = '1c6871', 'e9ce96', '436244', 'b65454'
SILVER, BLUED = 'b2bab7', '484c51'


def roll(m, dye, style, radius, length):
    """The spiral is a curled fabric edge with one continuous folded lip."""
    with m.at(basis=rx(90)):
        h = length*.5
        r = radius
        def twist(p, angle, y):
            a = 1.5*np.sin(angle*5. + y*.013)
            p[..., 1] += 3*np.sin(angle*4.)+.025*p[..., 0]
            p[..., 0] += a
            p[..., 2] += a*.73
            return p

        m.lathe([(-h, 0), (-h, r-9), (-h+5, r-2), (-h+15, r),
                 (-h+73, r-3), (0, r+1), (h-83, r-3), (h-14, r),
                 (h-4, r-4), (h, r-8), (h, 18), (h-5, 16), (h-49, 16), (h-50, 0)],
                dye, style, 24, warp=twist)
        # Exposed selvedge, stitched seam and two braided ties.
        m.lathe([(h-47, r+1), (h-16, r+2)], tint(dye, .73), BRAID, 24, warp=twist)
        m.ring((0, h-49, 0), r+1, 2.7, IVORY, STITCH, 24, 4)
        # The final wrap has an exposed seam with a slightly raised hem.
        y = np.linspace(-h+14, h-49, 18)
        a = pi+.58+.036*np.sin(y*.023)
        radius = np.interp(y, [-h, -h+73, 0, h-83, h], [r, r-2, r+1, r-2, r])+2
        m.tube(xyz(radius*np.sin(a), y, radius*np.cos(a)), 3.8, tint(dye, .61), STITCH)
        for k in SIDES:
            y = (h-106)*k
            for i in [-5, 5]:
                m.ring((0, y+i, 0), r, 5.7, HEMP, ROPE, 24, 5)
            if k == 1:
                m.oval((0, y, -r-3), (16, 12, 11), CORD, ROPE, 8, 5)
                for s in SIDES:
                    with m.at((0, y, -r), rz(s*23)):
                        m.tube(bezier([(0, 0, -3), (25*s, 49, -19), (52*s, 38, -9),
                                       (28*s, 9, -5), (0, 0, -3)]), 4, HEMP, ROPE, 5)
        for edge in SIDES:
            t = np.linspace(0, 1, 97)
            a = tau*4.45*t
            size = 17.+t*(r-21.)
            height = h+3.1*np.sin(4*a)+size*np.sin(a)*.025
            p = xyz(size*np.sin(a), edge*(height+2), size*np.cos(a))
            m.tube(p, 4.2, tint(dye, .46), WOOL, 4)
            m.tube(p+Y*4*edge, 1.8, tint(dye, 1.34), STITCH, 4)
            m.ring((0, edge*h, 0), 16, 4, HIDE, LEATHER, 15, 4)


def sample(m):
    """A length of blue brocade runs under the bolts and over the rounded rail."""
    u = np.linspace(-1., 1., 35)[None, :]
    distance = np.r_[np.linspace(0, 935, 14), np.linspace(945, 1000, 10),
                     np.linspace(1010, 1128, 9)][:, None]

    def lay(x, v, lift=0):
        # The bolt stack flattens the folds towards the back.
        angle = np.clip((v-941)/46, 0, pi*.5)
        front = np.maximum(0, v-1014)
        weight = np.clip((v-694)/330, 0, 1)
        ripple = 8*np.sin(x*11+v*.003) + 4*np.cos(x*21+v*.013)
        fold = weight*(14+ripple)+2+lift
        y = 1038-46*(1.-np.cos(angle)) - front*(.89+.10*x) + fold*np.cos(angle)
        z = 614+np.minimum(v, 941)+(46+fold)*np.sin(angle)
        return xyz(-761 + x*366 + 16*np.sin(v*.005), y, z)

    m.grid(lay(u, distance), INDIGO, DAMASK, uv=(u*366, distance), flip=True)
    for s in SIDES:
        edge = np.linspace(.84, .99, 5)[None, :]*s
        m.grid(lay(edge, distance, 3), TEAL, BRAID, flip=s>0)
        for k in (.825, 1.):
            m.tube(lay(k*s, distance[:, 0], 5), 4, IVORY, STITCH, 5)
    binding = np.linspace(1063, 1111, 5)[:, None]
    m.grid(lay(u, binding, 4), TEAL, BRAID, flip=True)
    for h in (1058, 1117):
        m.tube(lay(u, h, 5)[0], 4, GILT, STITCH, 5)
    for x in np.linspace(-.97, .97, 27):
        p = lay(x, 1128.)
        m.tube([p, p-Y*18, p-Y*(25+4*cos(16*x))], [5, 5, 7], IVORY, STITCH, 5)


def bundles(m):
    sample(m)
    # Stagger the ends of the bolts instead of presenting a straight shelf.
    for sign, palette in zip(SIDES, [[TEAL, ROSE, AMBER, PLUM, INDIGO],
                                      [INDIGO, PLUM, TEAL, MADDER, AMBER]]):
        for i, dye in enumerate(palette):
            top = i >= 3
            x = sign*((650+(i-3)*232) if top else (534+i*232))
            z = 1037+sin(i*4.6+sign)*37
            y = (1342 if top else 1145)+(8 if sign<0 else 0)
            with m.at((x, y, z), ry(sign*2.7) @ rz(sign*(13*i-32))):
                roll(m, dye, [WOOL, VELVET, DAMASK][i%3], 115, 615+29*(i%3))


def cushion(m):
    with m.at((0, 0, 0)):
        ring_band(m, 9, 79, 18, WALNUT, WOOD, 24)
        m.oval((0, 42, 0), (81, 57, 81), MADDER, VELVET, 20, 10)
        for i in range(6):
            with m.at(basis=ry(i*60)):
                a = np.linspace(0, 2.2, 14)
                m.tube(xyz(0., 42+57*np.cos(a), 81*np.sin(a)), 2., 'e0915c', STITCH, 4)
                start = np.array([0, 79, 36])
                tip = np.array([13, 136+14*sin(i*2), 57+11*cos(i)])
                m.tube([start, tip], 1.8, SILVER, METAL, 4)
                m.oval(tip, 6, [IVORY, GILT, TEAL][i%3], GLAZE, 8, 4)
        m.oval((0, 99, 0), (11, 6, 11), GILT, BRASS, 8, 5)


def needlework(m):
    """A red rosette with the trailing stems picked out in silk."""
    # Stitch a border along the visible hem, leaving the cut edge by the shears free.
    for z in (180, 192):
        m.tube([(-232, 1, z), (232, 1, z)], 1.7, MADDER, STITCH, 5)
    with m.at((-44, 1, 108)):
        for s in SIDES:
            scale = .43 if s == 1 else 1.
            stem = bezier([(0, 0, 26), (s*45*scale, 0, 90), (s*148*scale, 0, 16),
                           (s*183*scale, 0, 42)], 18)
            m.tube(stem, 2.4, TEAL, STITCH)
            tips = (4, 10) if s == 1 else (5, 8, 11, 14)
            for i, t in enumerate(tips):
                with m.at(stem[t], ry(s*(51 if i%2 else 123))):
                    m.oval((0, .6, 14), (6.1, 2.1, 16), JADE, STITCH, 8, 4)
                    m.tube([(0, 3, 0), (0, 3, 22)], 1.1, AMBER, STITCH, 4)
        for k in range(8):
            with m.at(basis=ry(k*45+18)):
                m.oval((0, 1, 25), (11, 3, 19), MADDER, STITCH, 10, 5)
                m.tube([(0, 4, 10), (0, 4, 34)], 1.75, ROSE, STITCH, 5)
        m.ring((0, 3, 0), 12, 3, PLUM, STITCH)
        m.oval((0, 3, 0), (11, 4, 11), AMBER, STITCH)

    # A brass-rimmed thimble. Pits are staggered around the tapered wall.
    with m.at((188, .3, -75)):
        m.lathe([(0, 19), (5, 20), (35, 16), (39, 13), (40, 0)], SILVER, METAL)
        for y, r in [(4, 20), (12, 19)]:
            m.ring((0, y, 0), r, 2, GILT, BRASS, 20, 5)
        for j in range(3):
            for i in range(14):
                with m.at(basis=ry((i+.5*j)*360/14)):
                    m.oval((0, 18+7*j, 18.5-j), (1.7, 1.8, 1.), BLUED, METAL, 6, 3)


def workbench(m):
    # Half-finished cloth, buttons and open shears.
    worktop(m)
    with m.at((-31, 1031, 1024), ry(-8)):
        for i, (color, kind) in enumerate([(INDIGO, DAMASK), (PLUM, VELVET), (IVORY, LINEN)]):
            y = 15+i*29
            m.box((0, y, 0), (522-i*6, 33, 431), color, kind, 15, rz(.24*i), cuts=10,
                  top_cuts=(12, 9))
            m.tube([(-232, y+1, 215), (0, y+1, 217), (233, y+1, 216)], 2.,
                   tint(color, .6), STITCH, 5)
        with m.at((0, 89.5, 0), rz(.48)):
            needlework(m)
        with m.at((-81, 106, -24), ry(-53) @ rx(90)):
            shears(m, 1.78)
        for dx, dz, r in [(40, 83, 22), (103, 56, 20), (123, 121, 19), (179, 69, 17)]:
            with m.at((dx, 91, dz)):
                m.lathe([(0, r), (7, r), (9, r*.8), (6, r*.6), (6, 0)], GILT, BRASS, 15)
                for s in SIDES:
                    m.oval((s*5, 6, 0), 2.9, HIDE, WOOL, 6, 4)
    with m.at((323, 1031, 1293), ry(-8)):
        cushion(m)
    for i, x in enumerate([-283, -178, 271]):
        with m.at((x, 1031, 691+i*15)):
            spool(m, [MADDER, AMBER, TEAL][i])
    # A curl of indigo thread trails from the cushion across the worktop.
    path = bezier([(306, 1059, 1296), (386, 1033, 1374), (125, 1033, 1418),
                   (213, 1033, 1196), (267, 1033, 1355), (68, 1033, 1327)], 27)
    m.tube(path, 2.5, INDIGO, WOOL, 5)
    # A long needle with its eye threaded at the loose end.
    with m.at((68, 1033, 1327), ry(-117)):
        m.ring(O, (3.4, 1, 6), 1.4, SILVER, METAL, 10, 4)
        m.tube([(0, 0, 4), (0, 0, 83), (0, 0, 109)], [2, 1.6, .18], SILVER, METAL)


def stand(m):
    # Turned oak hat block with an iron foot and brass collar.
    m.lathe([(0, 0), (1, 154), (11, 164), (23, 164), (38, 129), (42, 84),
             (50, 77), (58, 60), (92, 48), (133, 34), (154, 37), (173, 45),
             (196, 44), (219, 97), (283, 125), (331, 106), (367, 57), (372, 0)],
            OAK, WOOD, 20)
    ring_band(m, 16, 167, 23, IRON, METAL, 24)
    ring_band(m, 54, 74, 15, BRONZE, BRASS, 20)
    ring_band(m, 167, 48, 24, GILT, BRASS, 18)
    for i in range(8):
        with m.at(basis=ry(45*i)):
            pin(m, (0, 16, 167), 5, GILT)


def nasal_helm(m):
    # Segmented steel dome, breeched by a broad central strap and nasal.
    m.lathe([(-8, 151), (-9, 176), (5, 177), (54, 173), (110, 155), (162, 124),
             (198, 83), (227, 28), (233, 0)], BLUED, METAL, 36)
    for i in range(8):
        with m.at(basis=ry(i*45)):
            a = np.linspace(-.344, .344, 6)[None, :]
            h = np.array([36, 61, 110, 162, 198, 226])[:, None]
            r = np.array([179, 176, 159, 128, 87, 32])[:, None]
            m.grid(xyz(r*np.sin(a), h, r*np.cos(a)), '989c9c', METAL)
            ridge = xyz(r[:, 0]*sin(pi/8), h[:, 0], r[:, 0]*cos(pi/8))
            m.tube(ridge, 6, BRONZE, BRASS, 6)
            for k in (1, 3):
                pin(m, ridge[k], 7, GILT)
    ring_band(m, 22, 185, 56, BRONZE, BRASS, 36)
    for h in [-5, 51]:
        m.ring((0, h, 0), 184, 5, GILT, BRASS, 36, 5)
    for i in range(20):
        with m.at(basis=ry(18*i+9)):
            m.box((0, 22, 184), (24, 24, 4), IRON, METAL, 1, rz(45))
            pin(m, (0, 22, 188), 8, GILT)
    m.lathe([(207, 72), (224, 52), (232, 24), (248, 20), (264, 0)], BRONZE, BRASS, 20)
    # Flared nasal, two rolled cheek guards and the leather chin straps.
    y = np.array([-146, -124, -91, -28, 22, 67, 109, 162, 199, 222])[:, None]
    width = np.array([5, 28, 21, 17, 33, 25, 21, 15, 13, 7])[:, None]
    z = np.array([217, 220, 211, 199, 193, 179, 163, 132, 90, 45])[:, None]
    p = xyz(width*np.array([-1, 0, 1]), y, z+np.array([-6, 4, -6]))
    m.grid(p, SILVER, METAL)
    m.tube(p[:, 1]+Z, 4, GILT, BRASS)
    for s in SIDES:
        m.tube(p[:, s+1], 4, BRONZE, BRASS)
        with m.at(basis=np.diag([s, 1., 1.])):
            arc = np.linspace(.92, 2.26, 11)[None, :]
            t = np.linspace(0, 1, 5)[:, None]
            r = 183-48*(1-t)**2
            y = 8-(1-t)*(154-81*(arc-1.42)**2)
            guard = xyz(r*np.sin(arc), y, r*np.cos(arc))
            m.grid(guard, '797d7d', METAL)
            m.tube(guard[0], 6, BRONZE, BRASS)
            m.tube(guard[:, 0], 5, BRONZE, BRASS)
            for i in (1, 5, 9):
                pin(m, guard[1, i], 8, GILT, X)
    strap = bezier([(-141, -120, 27), (-93, -223, 122), (44, -218, 90), (135, -124, 26)], 14)
    m.grid(np.stack((strap-Z*15, strap+Z*15), axis=1), HIDE, LEATHER)


def kettle_helm(m):
    # A shallow kettle hat, turned-down outward brim with a rolled edge.
    m.lathe([(-7, 126), (-59, 228), (-56, 239), (-43, 230), (16, 160), (55, 157),
             (93, 154), (139, 131), (168, 96), (180, 51), (181, 0)], 'a4acb2', METAL, 32)
    m.ring((0, -55, 0), 235, 8, BLUED, METAL, 32, 6)
    m.ring((0, -49, 0), 230, 4, GILT, BRASS, 32, 5)
    ring_band(m, 45, 165, 52, DARK, LEATHER)
    for y in (22, 67):
        m.ring((0, y, 0), 165, 5, COPPER, BRASS, 32, 5)
    for i in range(16):
        with m.at(basis=ry(i*22.5)):
            pin(m, (0, 44, 165), 11, BRONZE)
            pin(m, (0, -30, 216), 7, BRONZE, rx(49) @ Y)
            if i%4 == 0:
                m.tube([(0, 65, 157), (0, 96, 155), (0, 141, 132), (0, 170, 97),
                        (0, 184, 55), (0, 187, 10)], 8, BLUED, METAL, 6)
    m.oval((0, 184, 0), (32, 12, 32), BRONZE, BRASS)
    for sign in SIDES:
        # Twist the leather towards the open buckle. Both buckles hang clear of the block.
        strap = bezier([(sign*139, 29, 34), (sign*143, -79, 73),
                        (sign*117, -105, 92), (sign*104, -154, 76)], 10)
        angle = np.linspace(1.46, .52, len(strap))
        across = xyz(np.cos(angle), -.14*sign, np.sin(angle)*sign)
        m.grid(np.stack((strap-across*15, strap+across*15), axis=1), HIDE, LEATHER, flip=True)
        for edge in SIDES:
            m.tube(strap+edge*across*14, 2.2, DARK, LEATHER, 5)
        with m.at(strap[-1], ry(-30*sign) @ rz(-13*sign)):
            m.ring((0, -16, 0), (16, 1, 18), 3.2, BRONZE, BRASS, 12, 5, rx(90))
            m.tube([(0, 0, 1), (0, -20, 2), (0, -35, 4)], 2, GILT, BRASS, 5)
            pin(m, (0, 9, 0), 5, GILT)


def helmets(m):
    for sign in SIDES:
        with m.at((1464*sign, 1031, 1019), ry(-sign*17)):
            stand(m)
            with m.at((0, 235, 0), rx(-4)):
                if sign < 0:
                    nasal_helm(m)
                else:
                    kettle_helm(m)


def shield(m):
    # A shallow crowned disk of painted planks. Each sun ray and the brass
    # binding follow the same camber, right out to the rivets.
    def face(x, y, lift=0):
        return xyz(x, y, 101-64*(x*x+y*y)/(560*560)+lift)

    with m.at((1155, 1844, -902), ry(-4) @ rx(-4)):
        with m.at(basis=rx(90)):
            m.lathe([(-44, 0), (-44, 521), (-39, 545), (18, 551), (27, 540),
                     (91, 230), (93, 0)], WALNUT, WOOD, 48)
            ring_band(m, 3, 560, 92, BLUED, METAL, 64, 13)
            for y, r in [(40, 557), (57, 502), (66, 468)]:
                m.ring((0, y, 0), r, 9 if r!=468 else 4, GILT, BRASS, 60, 6)
        for i in range(-5, 6):
            x = np.linspace(94*i-45, 94*i+45, 5)[None, :]
            y = np.linspace(-1, 1, 14)[:, None]*np.sqrt(524**2-x*x)
            m.grid(face(x, y), tint('19586a', 1+sin(i*4.6)*.09), PAINT, uv=(x+i*71, y))
        # Face binding, dark recess and bright turned rim.
        a = np.linspace(0, tau, 65)[None, :]
        r = np.array([556, 547, 523, 498, 492])[:, None]
        m.grid(face(r*np.sin(a), r*np.cos(a), np.array([1, 8, 10, 7, 0])[:, None]),
               BRONZE, BRASS, wrap=True, flip=True)
        for i in range(32):
            with m.at(basis=rz(i*11.25)):
                m.oval((0, 526, 54), (17, 17, 8), BLUED, METAL, 9, 5)
                pin(m, (0, 526, 60), 10, GILT)
                if i%2 == 0:
                    m.box((0, 431, 67), (25, 25, 6), BRONZE, BRASS, 2, rz(45))
                else:
                    pin(m, (0, 442, 63), 6, BRONZE)
        for i in range(12):
            with m.at(basis=rz(i*30)):
                t = np.linspace(0, 1, 12)[:, None]
                y = 115+t*(301 if i%3==0 else 244)
                curve = 162*t**1.25-44*t
                width = (49+18*np.sin(t*pi))*(1-t**1.16)
                x = curve+width*np.array([-1., 0, 1.])
                ray = face(x, y, 9+(1.-t)*np.array([0., 18, 0.]))
                m.grid(ray, np.array([rgb('bc722a'), rgb('f3c369'), rgb('d58d32')]), BRASS)
                m.tube(ray[:, 1], np.linspace(5, 1, len(t)), GILT, BRASS, 5)
                # Enamel pips separate the curled rays.
                m.oval(face(23, 280, 6), (11, 11, 5), GILT, BRASS, 9, 4)
        with m.at(basis=rx(90)):
            m.lathe([(91, 193), (110, 197), (117, 184), (120, 157), (143, 143),
                     (183, 122), (225, 85), (242, 47), (249, 0)], 'ba833d', BRASS, 32)
            m.ring((0, 123, 0), 149, 10, GILT, BRASS, 32, 6)
            m.ring((0, 119, 0), 185, 6, BLUED, METAL, 32, 6)
        for i in range(12):
            with m.at(basis=rz(30*i)):
                pin(m, (0, 170, 118), 10, SILVER)
        m.ring((0, 246, 0), 26, 6, GILT, BRASS, 18, 6, rx(90))
        m.oval((0, 0, 249), (21, 21, 14), '1a8b83', GLAZE)
        for x in (-267, 267):
            m.box((x, 0, -89), (96, 701, 103), WALNUT, WOOD, 5)


def mantle(m, index, color, kind):
    """Two panels fall from shaped shoulders, revealing the contrasting lining."""
    bottom = [1006, 878, 1082, 925][index]
    drop = 2176-bottom
    lining = [IVORY, '537a91', '673b28', 'cb8779'][index]
    edging = ['d5b986', 'c28a36', '5c391f', 'ad6b77'][index]
    facing = [51, 36, 27, 21][index]
    opening = [.38, .23, .62, .31][index]
    for s in SIDES:
        m.bar((0, 2260, 0), (s*147, 2130, 0), (26, 34), WALNUT, WOOD, 5)
    m.tube([(0, 2210, 0), (0, 2359, 0)], 7, BRONZE, BRASS)
    m.ring((0, 2406, 0), (48, 1, 49), 8, GILT, BRASS, 18, 5, rz(90))

    def panel(s, u, t, offset=0):
        # u runs around the body, t runs down from the neck to the hem.
        gap = -.12 + .15*np.sin(4*t)+opening*t**1.43
        a = (pi-gap)*u+gap
        crease = 9*np.sin(8*a+s*t*1.6)+6*np.sin(13*a-t*1.7)
        r = 147+15*np.cos(5.2*t)+21*t+crease - 29*(1-t)**7
        width = r*np.sin(a)
        height = 2176-drop*t-(26+97*np.maximum(0.,np.cos(a))**3)*(1-t)**6
        height += t**5 * (59*np.cos(a)+14*np.cos(6*a+index)+35*s*np.sin(a))
        sway = 8*np.cos(3*t+index)
        depth = (72+crease*1.18)*np.cos(a)+6*np.sin(a*7)+21*np.sin(4*t+index)
        depth *= 1.-.40*(1-t)**7
        return xyz(s*(width+offset*np.sin(a))+sway, height, depth+offset*np.cos(a))

    u = np.linspace(0, 1, 35)[None, :]
    t = np.linspace(1., 0, 29)[:, None]
    for s in SIDES:
        edge = panel(s, u, t)
        m.grid(edge, color, kind, flip=s<0, uv=(u*392, t*drop))
        # Piped hems, a turned lapel, and an inset band following the folds.
        hem = 1.-np.linspace(17., 17.+facing, 4)[:, None]/drop
        m.grid(panel(s, u, hem, 4), edging, BRAID, flip=s<0)
        m.tube(panel(s, u, hem[-1], 6)[0], 3, GILT, STITCH, 5)
        m.tube(edge[0], 4.7, edging, VELVET, 6)
        welt = np.linspace(0, .051, 5)[None, :]
        m.grid(panel(s, welt, t, 5), edging, BRAID, flip=s<0)
        m.tube(panel(s, 0, t[:, 0], 6), 4, IVORY if index==0 else GILT, STITCH)
    # Dark wool lining shows between the front edges.
    u = np.linspace(-1, 1, 15)[None, :]
    m.grid(xyz(108*u, 2100-t*(drop-155), -26+16*np.sin(u*6+t)),
           tint(lining,.65), WOOL)

    # A rolled hood with a visible lining and a hollow under the hanger.
    # Gathers fan out from the clasp instead of a rigid collar.
    def collar(p, a, h):
        lip = np.maximum(0.,np.cos(a))
        p[..., 1] += 5*np.sin(7*a)+(15+7*index)*np.sin(2*a) - 87*lip**3
        p[..., 2] += 17*lip**3+6*np.sin(8*a+.014*h)
        p[..., 0] += 7*np.sin(4*a+.009*h)
        return p

    with m.at((0, 2180, 0), np.diag([1., [1.01, .81, .67, 1.14][index], 1.])):
        m.lathe([(-91, 176, 112), (-72, 179, 118), (-19, 170, 105),
                 (16, 155, 102), (33, 166, 99), (71, 131, 84), (99, 112, 78),
                 (113, 93, 73), (108, 88, 66)], color, VELVET, 40, warp=collar)
        m.lathe([(109, 89, 67), (68, 96, 61), (-4, 99, 59), (-26, 37, 21),
                 (-29, 0, 0)], tint(lining,.69), WOOL, 40, warp=collar)
        m.lathe([(-91, 164, 112), (-93, 175, 114), (-86, 181, 120),
                 (-92+facing, 177, 115), (-85+facing, 174, 108)],
                edging, BRAID, 40, warp=collar)
        a = np.linspace(0, tau, 45)
        for h, w, r in [(110, 93, 73), (-87, 181, 119), (-93+facing, 177, 116)]:
            p = collar(xyz(w*np.sin(a), h, r*np.cos(a)), a, h)
            m.tube(p, 4, IVORY if index==0 else GILT, STITCH, 5, loop=True)
    # Fastening chain and enamel studs on a pair of fluted brass discs.
    y = [2034, 2063, 2085, 2004][index]
    x = np.linspace(-50, 50, 12)
    m.tube(xyz(x, y-28+28*(x/50)**2, 133), 4.5, GILT, ROPE, 6)
    for s in SIDES:
        with m.at((47*s, y, 128), ry(17*s)):
            m.oval(O, (22, 22, 14), BRONZE, BRASS, 13, 6)
            m.ring((0, 0, 12), 15, 3.5, GILT, BRASS, 14, 5, rx(90))
            m.oval((0, 0, 12), (11, 11, 8), [MADDER, '3b9296', JADE, ROSE][index], GLAZE)


def racks(m):
    # A rail of four mantles and a pair of wrought wall brackets.
    m.tube([(-1795, 2406, -755), (-524, 2406, -755)], 30, WALNUT, WOOD, 14, cap=True)
    for x in [-1757, -560]:
        m.box((x, 2350, -1061), (76, 195, 59), IRON, METAL, 4)
        m.tube([(x, 2406, -1048), (x, 2406, -761)], 21, IRON, METAL, 9)
        m.bar((x, 2278, -1040), (x, 2401, -800), 23, IRON, METAL, 4, X)
        m.oval((x, 2406, -755), 43, BRONZE, BRASS, 10, 6)
    dyes = [MADDER, INDIGO, AMBER, PLUM]
    for i, dye in enumerate(dyes):
        with m.at((-1596+287*i, 0, -755), ry(32+i*3),
                  motion=lambda p: np.maximum(0., 2010-p[:, 1])*.00015):
            mantle(m, i, dye, [VELVET, DAMASK, WOOL, DAMASK][i])
    # Folded woollens & upright bobbins fit on the shelf below the shield.
    with m.at((1168, 990, -802)):
        m.box(O, (1189, 52, 518), OAK, WOOD, 9, cuts=6, top_cuts=(26, 13))
        for x in (-453, 451):
            m.bar((x, -17, 211), (x, -429, -252), 56, OAK, WOOD, 5, X)
            pin(m, (x, 1, 260), 14, GILT)
        for k, color in enumerate([PLUM, MADDER, MOSS, AMBER]):
            with m.at((218+10*sin(k*2), 57+57*k, 4), ry(k*5-9)):
                m.box(O, (554, 63, 337), color, VELVET, 30, cuts=8)
                for side in SIDES:
                    m.box((side*202, 0, 0), (45, 67, 341), tint(color,.58), BRAID, 19)
                m.tube([(-249, 0, 168), (0, 0, 169), (249, 0, 168)], 3, tint(color,.67), WOOL)
        for i, color in enumerate([INDIGO, AMBER, ROSE, MOSS, IVORY, MADDER]):
            with m.at((-509+i%3*148, 26, 147 if i<3 else 15), ry(i*13)*1.24):
                spool(m, color)


def fabrics(m):
    workbench(m)
    bundles(m)
    helmets(m)
    shield(m)
    racks(m)
