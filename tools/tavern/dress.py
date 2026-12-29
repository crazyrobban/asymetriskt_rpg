"""Astrid's apron, fitted stays, gathered linen sleeves and brass fittings."""
from math import pi, tau
import numpy as np
from mesh import (X, Y, Z, SIDES, LINEN, WOOL, VELVET, BRAID, LEATHER, BRASS, ROPE,
                  DAMASK, blend, tint, xyz, smooth, rx, ry, rz, bezier)
from craft import GOLD, BRONZE, GREEN, SILK, ENAMEL, SKIN

BARLEY, CREAM, FLAX = 'edb850', 'f6ddb5', 'c59868'
MADDER, PORT, PLUM, LEAF = 'b02a3f', '832039', '3b1725', '375034'
LEATHER_DYE = '58302b'


def waist(p):
    return blend('Hips', 'Torso', smooth(950, 1095, p[:, 1]))


def give(p):
    """Signed weights put the spring at the fullest point, fixed at seams."""
    x, y, z = p.T
    return (np.tanh(x/25)*smooth(1158, 1314, y)*smooth(1507, 1361, y)
            * smooth(62, 193, z))


def bodice(m):
    # Draping the trim from the same surface keeps seams and stitches together
    # when the cloth and its supporting bones move at different rates.
    height, width, depth, offset = np.array([
        (1037, 165, 128, 15), (1098, 152, 119, 17), (1145, 151, 117, 18),
        (1200, 164, 125, 19), (1247, 176, 132, 22), (1291, 182, 136, 22),
        (1340, 189, 138, 19), (1400, 195, 129, 10), (1444, 192, 109, 0),
        (1474, 174, 95, -2), (1490, 132, 86, -9), (1516, 101, 73, -13),
        (1533, 81, 64, -15), (1542, 67, 55, -14)]).T

    def neckline(a):
        # A low gathered heart at centre front, rising under the two straps.
        t = abs(a)
        return 1362 - 30*np.exp(-(t/.145)**2) + 84*smooth(.37, .98, t) + 44*smooth(.96, 2.03, t)

    def cloth(a, h, extra=0):
        s, c = np.sin(a), np.cos(a)
        x = np.interp(h, height, width)*s
        z = np.interp(h, height, depth)*c+np.interp(h, height, offset)
        # Pinch the gathered front of the blouse into the stays. Both the
        # cloth and the skin above it follow the same fitted surface.
        y = (h-1324)/98
        fullness = np.exp(-y*y*(1.72-.87*smooth(1263, 1370, h)))
        rounding = np.exp(-((np.sqrt(18**2+x*x)-76)/99)**2)
        centre = np.exp(-(x/(11+.25*np.maximum(0, h-1360)))**2)
        curves = .12+.88*rounding - .34*centre*smooth(1295, 1344, h)
        z += 94*fullness*curves*smooth(0, .61, c)
        x += 16*s*fullness*smooth(-.1, .6, c)
        # Shallow hollows at the collarbones and the hollow of the throat.
        collar = (h-1453-.156*abs(x))/9
        z += (3.4*np.exp(-collar**2)-2.4*np.exp(-((collar-1.6)/1.2)**2))*smooth(3, 44, abs(x))*smooth(.5, .95, c)
        z -= 4.5*np.exp(-((h-1471)/16)**2-(x/21)**2)*smooth(.6, 1, c)
        hem = neckline(a)-h
        ripple = (.5*np.sin(23*a+.021*h)+.6*np.cos(31*a-.012*h)+.35*np.sin(14*a+.053*h))
        gather = (1-.7*fullness)*smooth(1218, 1241, h)*smooth(-3, 28, hem)
        draw = np.cos(83*a+.012*h)*smooth(83, 8, hem)*smooth(-1, 13, hem)
        f = ripple*gather*5.2 + draw*2.7 + extra
        return xyz(x+s*f, h, z+c*f)

    # Common boundary vertices keep the scalloped trim, skin and chemise
    # watertight as the two sides of the bodice move independently.
    a = np.linspace(-pi, pi, 241)[None, :]
    cut = neckline(a)
    h = np.linspace(0, 1, 23)[:, None]
    linen = np.concatenate((np.array([[1037], [1098], [1145], [1200]])+a*0, 1218+(cut-1218)*h))
    m.grid(cloth(a, linen), CREAM, LINEN, wrap=True)
    top = cloth(a, cut+(1542-cut)*h)
    x, y, z = np.moveaxis(top, -1, 0)
    # Model the softer shadow under the collarbones and at the centre
    # gather. Baking the broad tones here keeps them attached to the skin.
    gap = 6.2 + np.maximum(0, y-1355)*.24
    fold = np.exp(-(x/gap)**2)*smooth(1421, 1343, y)
    planes = np.exp(-((abs(x)-59)/42)**2-((y-1394)/47)**2)
    bone = (y-1455-.166*abs(x))/8.
    collar = (.085*np.exp(-bone**2)-.075*np.exp(-((bone-1.6)/1.4)**2))*smooth(3, 41, abs(x))
    throat = np.exp(-((y-1478)/18)**2-(x/23)**2)
    shade = 1.+(.085*planes - .40*fold + collar - .11*throat)*smooth(40, 100, z)
    m.grid(top, tint('b68167', shade), SKIN, uv=(x, y), wrap=True)

    # Pleated eyelet lace with a turned welt, gold stitching and a narrow
    # wine ribbon. Its outer edge follows every fold of the linen beneath.
    trim = np.linspace(-pi, pi, 481)[None, :]
    t = np.linspace(0., 1., 6)[:, None]
    scallop = .5+.5*np.cos(trim*64.)
    lip = neckline(trim)-3 + t*(7+5*scallop)
    lace = cloth(trim, lip, 3.2 + (3*scallop+3)*t)
    m.grid(lace, 'ffe9ce', LINEN, wrap=True)
    m.tube(lace[-1], 1.6, FLAX, SILK, 5, loop=True)
    for shift, r, dye, kind in [(0, 4.8, 'ffe9cf', LINEN), (-6, 3, PORT, VELVET), (-10, 1.6, BARLEY, WOOL)]:
        m.tube(cloth(a[0], cut[0]+shift, 4.4), r, dye, kind, 6, loop=True)
    # A hand-tied bow gathers the front at its lowest point.
    with m.at(cloth(0, 1329, 14), rx(-20)):
        for s in SIDES:
            path = [(s*2, 0, 0), (s*31, 25, 30), (s*43, -5, 32), (s*4, -2, 5)]
            m.tube(bezier(path, 24), 4.5, MADDER, VELVET)
            tail = bezier([(0, -2, 0), (s*9, -15, 15), (s*26, -25, 26), (s*19, -51, 15)], 20)
            m.tube(tail, 4, MADDER, VELVET, 6, cap=True)
            m.oval(tail[-1], 4.5, GOLD, BRASS)
        m.oval((0, 0, 5), (9, 8, 7), GOLD, BRASS)
        m.oval((0, 0, 9), (6, 5, 5), GREEN, ENAMEL)

    def edge(t):
        return 1256+92*smooth(.42, 1.49, abs(t))-21*np.exp(-(t/.19)**2)

    h = np.linspace(0, 1, 20)[:, None]
    m.grid(cloth(a, 1051+(edge(a)-1051)*h, 6), PORT, DAMASK, wrap=True)
    for y, shade, r in [(0, BARLEY, 3.6), (-9, PLUM, 4), (-15, GOLD, 1.7)]:
        m.tube(cloth(a[0], edge(a[0])+y, 10), r, shade, WOOL, loop=True)
    # Leather belt and matching piping.
    m.grid(cloth(a, np.array([[1065], [1088], [1117]]), 12), LEATHER_DYE, LEATHER, wrap=True)
    for y in (1069, 1114):
        m.tube(cloth(a[0], y, 12), 2.4, BRONZE, WOOL, loop=True)
    for s in SIDES:
        m.box((s*34, 1093, 159), (6, 59, 7), GOLD, BRASS, 1.8)
        m.box((0, 1093+s*27, 159), (68, 6, 7), GOLD, BRASS, 1.8)
        for t in (.53, .98, 1.7, 2.5):
            y = np.linspace(1116, edge(t)-14, 16)
            m.tube(cloth(t*s, y, 9.5), 3.8, PLUM, VELVET)
            m.tube(cloth((t+.034)*s, y, 9.7), 1.4, BARLEY, WOOL)
        for i in range(5):
            y = 1125+i*23
            p = cloth(.14*s, y, 12)
            m.ring(p, 5, 2, GOLD, BRASS, 9, 4, rx(90))
            t = np.linspace(0., 1., 9)
            m.tube(cloth(.14*s*(1-2*t), y+23*t, 14+s*1.8), 2.6, FLAX, ROPE, 5)

    # Burgundy shoulder ribbons through gilded rings.
    for s in SIDES:
        t = np.linspace(-1., 1., 11)[None, :]
        upper = np.linspace(0, 1, 29)[:, None]
        angle = s*((.95-.13*upper) + t*.106)
        strap = cloth(angle, 1289+upper*161, 7)
        # Work in surface coordinates around each shoulder. As the ribbon
        # turns over the top of the shoulder its width runs down the slope.
        arc = np.linspace(0, 1, 32)[:, None]
        back_angle = s*(2.26-t*.09)
        arc_a = angle[-1]*(1-arc) + back_angle*arc
        arc_h = 1450+(42-6.7*t)*np.sin(pi*arc)
        bridge = cloth(arc_a, arc_h, 5)
        rear_y = np.linspace(1450, 1345, 15)[:, None]
        rear = cloth(back_angle, rear_y, 7)
        strap = np.concatenate((strap, bridge[1:-1], rear))
        m.grid(strap, PORT, VELVET, flip=s < 0)
        for edge_points in (strap[:, 1], strap[:, -2]):
            m.tube(edge_points+Z, 1.95, BARLEY, WOOL)
        with m.at(strap[21, 5]+np.array([s*4, 0, 5]), ry(s*48) @ rx(-29)):
            m.ring((0, 0, 0), 23, 3.4, GOLD, BRASS, 19, 6, rx(90))
            m.oval((0, 0, 1), (17, 18, 8), BRONZE, BRASS)
            m.oval((0, 0, 4), (13, 14, 8), GREEN, ENAMEL)
    # A narrow velvet Trachtenkette with an enamel and pearl drop.
    m.lathe([(1524, 85, 67, 0, -14), (1531, 85, 68, 0, -14), (1547, 65, 55, 0, -13),
             (1549, 45, 37, 0, -13)], PLUM, VELVET, 48)
    for y, r, radius_z in [(1531, 85, 68), (1547, 65, 55)]:
        m.ring((0, y, -14), (r, 1, radius_z), 1.8, BARLEY, BRAID, 48)
    m.ring((0, 1529, 59), 7, 2, GOLD, BRASS, 16, 5, rx(90))
    with m.at(cloth(0., 1514, 7.), rx(-30)):
        m.oval((0, 0, 0), (15, 20, 6), GOLD, BRASS, 18)
        m.oval((0, 0, 3), (12, 16, 6), PLUM, VELVET, 16)
        m.oval((0, 0, 6), (9, 13, 7), GREEN, ENAMEL, 16)
        m.oval((0, -23, 0), (4, 7, 4), CREAM, SILK)


def sleeve(m, sign, side, *, slippers=True):
    def arm(p):
        x, y = abs(p[:, 0]), p[:, 1]
        shoulder = smooth(1399, 1520, y)*smooth(256, 143, x)
        elbow = smooth(1171, 1040, y)
        return {'Torso': shoulder, side+'Arm': 1-elbow-shoulder, side+'Forearm': elbow}

    with m.at(basis=np.diag([sign, 1, 1]), skin=arm):
        # Cuff fitted to the wrist. A full puff gathers above the elbow.
        profile = np.array([
            (873, 29, 34, 291, 41), (878, 40, 44, 291, 41), (927, 51, 56, 287, 36),
            (945, 59, 64, 284, 34), (957, 69, 73, 284, 33), (970, 69, 72, 283, 32),
            (1004, 63, 67, 281, 25), (1041, 68, 73, 277, 10), (1070, 65, 72, 275, 4),
            (1097, 67, 76, 271, 0), (1118, 63, 71, 269, 0), (1146, 70, 77, 266, 0),
            (1169, 62, 72, 263, 0), (1199, 52, 59, 258, 0), (1225, 58, 65, 254, 0),
            (1244, 64, 73, 251, 0), (1257, 77, 90, 248, 0), (1279, 91, 101, 246, 0),
            (1320, 95, 106, 241, 2), (1355, 90, 108, 234, 2), (1382, 95, 110, 228, 1),
            (1415, 95, 104, 221, 1), (1444, 83, 91, 213, 0), (1460, 68, 75, 204, -2),
            (1481, 51, 58, 193, -7), (1493, 32, 39, 183, -12), (1499, 0, 0, 167, -15)])

        def fold(p, a, y):
            amt = np.interp(y, [873, 936, 957, 1111, 1196, 1241, 1285, 1473, 1499],
                            [1, 2, 6, 6.5, 1, 1, 7.5, 4, 0])
            r = (.43*np.cos(6*a-y*.019)+.7*np.sin(11*a+y*.024)+.36*np.sin(18*a-y*.006))*amt
            return p+xyz(r*np.sin(a), amt*(np.sin(a*3+sign*.4)+.47*np.cos(a+y*.009)), r*np.cos(a))

        m.lathe(profile, CREAM, LINEN, 44, warp=fold)
        for centre, angle, r, depth, width in [((290, 902, 40), 4, 49, 54, 53),
                                               ((257, 1214, 0), 9, 66, 75, 49)]:
            with m.at(centre, rz(angle)):
                section = [(-width/2, -15), (-width/2, 0), (0, 3), (width/2, 0), (width/2, -15)]
                m.lathe([(y, r+v, depth+v) for y, v in section], PORT, DAMASK, 30)
                for s in SIDES:
                    m.ring((0, s*(width/2-2), 0), (r, 1, depth), 3, BARLEY, WOOL, 30)
                m.oval((r+2, 0, 0), (6, 8, 8), GOLD, BRASS)
        if not slippers:
            return
        # A felt slipper and tall upper, just visible below the hem.
        with m.at((104, 0, 0), skin=side+'Foot'):
            m.lathe([(2, 0, 0, 0, 67), (3, 72, 142, 0, 67), (18, 74, 142, 0, 67),
                     (52, 70, 131, 0, 59), (80, 63, 85, 0, 26), (128, 58, 64, 0, 0),
                     (190, 64, 68, 0, 0)], LEATHER_DYE, LEATHER, 22)


def apron(m):
    def skirt(a, y, extra=0):
        k = (1100-y)/1000
        pleat = (np.cos(21*a+k*2)+.45*np.cos(14*a-3*k)+.52*np.sin(10*a+k))*(4+10*k)
        w = np.interp(y, [82, 194, 571, 812, 925, 1076], [335, 318, 270, 247, 226, 169])
        return xyz((w+pleat+extra)*np.sin(a), y+12*k*np.cos(a*4), (w*.81+pleat+extra)*np.cos(a)+14)
    angles = np.linspace(-pi, pi, 101)[None, :]
    steps = np.linspace(95, 1095, 25)[:, None]
    m.grid(skirt(angles, steps), PORT, VELVET, wrap=True)
    m.grid(skirt(angles, np.array([[121], [164]]), 4), PLUM, BRAID, wrap=True)
    for y in (108, 184):
        m.tube(skirt(angles[0], y, 4), 3., BARLEY, WOOL, 5, loop=True)
    t = np.linspace(-1., 1., 49)[None, :]
    h = np.linspace(354, 1080, 26)[:, None]
    m.grid(skirt(t, h+22*t*t, 13), 'd6a874', LINEN)
    for y in (384, 419, 1046):
        m.grid(skirt(t, np.array([[y], [y+16]])+22*t*t, 16), PLUM, BRAID)
    for s in SIDES:
        m.tube(skirt(s, h[:, 0]+22, 16), 3., FLAX, WOOL)


def jewellery(m):
    with m.at(skin='Head'):
        for s in SIDES:
            with m.at((s*75, 1646, 9), ry(48*s)):
                m.ring((0, -13, 0), 14, 2.4, GOLD, BRASS, 16, 5, rx(90))
                m.oval((0, 0, 0), 6, GOLD, BRASS)
                m.oval((0, -26, 0), (6, 10, 6), GREEN, ENAMEL)
        with m.at((90, 1742, 52), ry(53) @ rx(-25)):
            for i in range(6):
                with m.at(basis=rz(i*60)):
                    m.oval((0, 15, 0), (9, 15, 7), MADDER, VELVET)
                    m.oval((5, 11, 6), (7, 10, 5), PORT, VELVET)
            m.oval((0, 0, 12), (10, 10, 9), GOLD, BRASS)


def bartender(m):
    with m.at(skin=waist):
        apron(m)
        with m.at(motion=give):
            bodice(m)
    for sign, side in zip(SIDES, ('Right', 'Left')):
        sleeve(m, sign, side)
    jewellery(m)
