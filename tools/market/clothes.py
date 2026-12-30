"""Fitted to the two adult Highhaven residents in the neutral human.glb pose."""
from math import pi, tau
import numpy as np
from mesh import (X, Y, Z, SIDES, LINEN, WOOL, VELVET, BRAID, LEATHER, BRASS, METAL, ROPE, WOOD,
                  GLAZE, DAMASK, STITCH, SCALE, blend, unit, xyz, smooth, rx, ry, rz, bezier, tint)
from produce import orchard

FLAX, CREAM, GOLD, BRONZE = 'dcbf98', 'e9d4ad', 'e9b251', 'b88339'
MOSS, PINE, MINT = '207463', '0c3935', '66ac81'
WINE, PLUM, MADDER = '792531', '451a2b', 'b5393b'
HIDE, DARK = '693625', '361c1a'


def trunk(p):
    return blend('Hips', 'Torso', smooth(953, 1085, p[:, 1]))


def sleeves(m, man):
    # The outer seams lean in to follow the shoulders. The inner folds flatten
    # under the arm as the gathered linen meets the fitted bodice.
    for sign, side in zip(SIDES, ('Right', 'Left')):
        def arms(p):
            y = p[:, 1]
            shoulder = smooth(1420, 1520, y) * smooth(282, 145, abs(p[:, 0]))
            elbow = smooth(1175, 1050, y)
            return {'Torso': shoulder, side+'Arm': 1-elbow-shoulder, side+'Forearm': elbow}

        with m.at(basis=np.diag([sign, 1, 1]), skin=arms):
            x = 323 if man else 294
            z = 43
            linen = 'd1ad80' if man else 'e2c197'
            hem = WINE if man else MOSS
            cuff = [(898, 17), (874, 18), (870, 27), (870, 45), (872, 48),
                    (877, 49), (927, 53), (938, 54), (939, 41)]
            with m.at((x, 0, z), ry(sign*8)):
                m.lathe(cuff, linen, LINEN, 24)
                for y, r in [(877, 49), (927, 53)]:
                    m.ring((0, y, 0), r, 2.4, hem, WOOL, 24)
                m.lathe([(882, 50), (904, 52)], hem, BRAID, 24)
                m.oval((28, 893, 43), (7, 7, 5), GOLD, BRASS)
            # height, width, depth, centre x, centre z and gather amplitude
            sleeve = [
                (921, 42, 44, x, z, 2), (935, 50, 51, x, z, 5),
                (940, 62, 69, x-2, z-5, 6), (952, 74, 81, x-7, 34, 8),
                (970, 81, 87, x-12, 29, 7), (1006, 82, 91, x-21, 20, 7),
                (1040, 77, 85, x-29, 18, 8), (1083, 70, 77, x-37, 10, 4),
                (1096, 75, 82, x-40, 4, 6), (1117, 81, 88, x-46, 1, 7),
                (1148, 77, 88, x-51, 0, 5), (1161, 79, 90, x-55, 0, 5),
                (1202, 75, 82, x-65, 0, 5), (1247, 70, 79, x-74, 0, 3),
                (1258, 71, 79, x-76, 0, 4), (1268, 80, 91, x-76, 0, 7),
                (1295, 88, 98, x-78, 4, 8), (1330, 93, 105, x-81, 6, 7),
                (1371, 95, 109, x-86, 7, 6), (1407, 92, 111, x-91, 4, 6),
                (1449, 83, 106, x-99, 2, 6), (1482, 67, 83, x-110, -5, 4),
                (1496, 47, 57, x-122, -9, 3), (1503, 25, 30, x-137, -12, 3),
                (1505, 0, 0, x-148, -15, 0)]
            shape = np.array(sleeve, float)
            shape[:, 1:3] *= (1-.109*smooth(946, 1230, shape[:, :1]))
            shape[:, 3] += 7*smooth(1280, 1440, shape[:, 0])
            if not man:
                shape[:, 1:3] *= .91
                shape[:, 3] -= 18*smooth(908, 1180, shape[:, 0])
                shape[:, 0] -= 14*smooth(1350, 1520, shape[:, 0])
            # Extra rings at the two garter edges keep the folds below the braid.
            ys = np.sort(np.r_[shape[:, 0], np.arange(1205, 1294, 9.)])
            shape = np.stack([np.interp(ys, shape[:, 0], c) for c in shape.T], axis=1)
            amp = shape[:, 5:6]
            centre = np.array([x-73-(0 if man else 18), 1245, 0])
            axis = rz(10)
            r, b = (73, 82) if man else (66, 75)

            def wrinkles(p, a, y):
                h = .018*y + sign*.74
                fold = amp*(.8*np.cos(a*10+h) + .43*np.sin(7*a-h*.53)
                            + .31*np.sin(5*a+2.7*h))
                rad = smooth(0, 35, shape[:, 1:2])
                p += xyz(fold*np.sin(a), (np.sin(a*3+h)*4 + np.cos(a+h)*7)*rad, fold*np.cos(a))
                local = (p-centre) @ axis
                edge = smooth(42, 22, np.abs(local[..., 1]))
                reach = np.hypot(local[..., 0]/(r-4), local[..., 2]/(b-4))
                local[..., ::2] *= (1-edge*(1.-1./np.maximum(1., reach)))[..., None]
                return local @ axis.T+centre

            m.lathe(shape[:, :5], linen, LINEN, 40, warp=wrinkles)
            with m.at(centre, axis):
                m.lathe([(-20, r-22, b-22), (-20, r-2, b-2), (-15, r, b),
                         (16, r, b), (20, r-2, b-2), (20, r-15, b-15)],
                        hem, BRAID, 28)
                for y in (-16, 16):
                    m.ring((0, y, 0), (r, 1, b), 2.4, GOLD, WOOL, 28)


def boot(m, sign, size, side=None):
    """The outfitter wears his own work. The sample pair has open tops."""
    def sole(p, a, y):
        p[:, :, 0] *= .94+.12*np.cos(a)
        return p

    with m.at(basis=np.diag([size, 1, size]), skin=side+'Foot' if side else None):
        m.lathe([(1, 0, 0, 0, 68), (1, 75, 141, 0, 68), (9, 82, 147, 0, 68),
                 (24, 81, 146, 0, 68), (27, 74, 142, 0, 68)], DARK, LEATHER, 24, warp=sole)
        m.lathe([(18, 77, 144, 0, 68), (31, 78, 143, 0, 68), (48, 77, 139, 0, 68),
                 (62, 74, 125, 0, 58), (72, 70, 101, 0, 36), (93, 63, 76, 0, 11),
                 (131, 60, 63, 0, 3), (162, 61, 63, 0, 3)], HIDE, LEATHER, 24, warp=sole)
        a = np.linspace(0, tau, 33)
        m.tube(xyz((.94+.12*np.cos(a))*np.sin(a)*82, 23, 68+146*np.cos(a)),
               2.7, 'b48651', STITCH, 5, loop=True)
        m.ring((0, 113, 5), (61, 1, 75), 7, DARK, LEATHER)
    with m.at(skin=side+'Shin' if side else None):
        m.lathe([(102, 57), (141, 62), (162, 69), (177, 64), (201, 72),
                 (222, 69), (323, 78), (346, 81)], HIDE, LEATHER)
        # Rolled cuff and a strap with a tongue buckle.
        m.lathe([(284, 78), (284, 88), (292, 89), (343, 86), (355, 81),
                 (354, 75), (347, 69), (310, 66), (195, 59), (177, 0)], DARK, LEATHER)
        m.ring((0, 296, 0), 89, 2.4, BRONZE, STITCH)
        m.ring((0, 352, 0), 81, 3, 'a66a42', STITCH)
        m.lathe([(220, 74), (249, 76)], '482521', LEATHER, 24)
        with m.at(basis=ry(sign*42)):
            for s in SIDES:
                m.box((18*s, 234, 77), (6, 39, 6), BRONZE, BRASS, 2)
                m.box((0, 234+17*s, 77), (39, 6, 6), BRONZE, BRASS, 2)
            m.box((8*sign, 234, 81), (24, 4, 4), GOLD, BRASS)
        if side is None:
            # Lacing and punched eyelets on the pair at the end of the counter.
            for j in range(5):
                h = 132+j*17
                for s in SIDES:
                    p = (19*s, h, 65)
                    m.ring(p, 5, 2, BRONZE, BRASS, 8, 4, rx(90))
                    if j:
                        m.tube([p, (0, h-9, 76+s*3), (-s*19, h-17, 65)], 3, DARK, ROPE, 5)


def boots(m):
    # A shallow oak tray holds both shoes clear of the bung and battens.
    with m.at((0, 970, 0), ry(17)):
        m.lathe([(0, 0), (0, 250), (9, 261), (19, 261), (23, 255)], '835131', WOOD, 32)
        m.ring((0, 11, 0), 260, 3.5, BRONZE, BRASS, 32, 4)
        # Plane the top in a single direction. A radial unwrap pinches at the centre.
        r = np.linspace(255, 0, 9)[:, None]
        angle = np.linspace(0, tau, 33)
        p = xyz(r*np.sin(angle), 23, r*np.cos(angle))
        m.grid(p, 'a16b40', WOOD, uv=(p[..., 0], p[..., 2]), wrap=True)
        for radius in (239, 246):
            m.ring((0, 22.8, 0), radius, 1.6, BRONZE, BRASS, 40, 4)
        for s in SIDES:
            with m.at((92*s, 23, -73+s*32), ry(15*s-10)):
                boot(m, s, 1.)


def shoes(m, man):
    for sign, side in zip(SIDES, ('Right', 'Left')):
        with m.at((sign*105, 0, 0)):
            boot(m, sign, 1 if man else .92, side)
        if man:
            def leg(p):
                return blend(side+'Shin', side+'Thigh', smooth(460, 564, p[:, 1]))
            with m.at((sign*105, 0, 0), skin=leg):
                m.lathe([(330, 66, 75), (369, 86, 84), (391, 90, 92), (439, 80, 87),
                         (509, 71, 84), (542, 87, 100), (581, 96, 116), (652, 107, 114),
                         (725, 109, 113), (812, 100, 103), (938, 93, 92)], '493639', WOOL, 24)


def rose(m, center, size, petals, button):
    with m.at(center, np.eye(3)*size):
        for i in range(6):
            with m.at(basis=rz(i*60)):
                m.oval((0, .54, 0), (.28, .52, .23), petals, VELVET, 8, 5)
        m.oval((0, 0, .09), (.39, .39, .32), button, BRASS, 10, 6)
        if size > 19:
            a = np.arange(6)*pi/3.+.24
            for grain in xyz(.21*np.sin(a), .21*np.cos(a), .34):
                m.oval(grain, .095, GOLD, BRASS, 6, 4)


def bodice(m, rings, color, kind, n=56, ripples=1.):
    """Sampled elliptical fitting chart. Use the same radii for the front trims."""
    profile = np.array(rings)
    y, width, front, back = profile.T
    z = (front-back)*.5
    depth = (front+back)*.5

    def fold(p, a, height):
        weight = (1.-np.cos(a)**6) * (.8+.2*np.sin(height*.06))
        f = (np.sin(a*15+height*.021)+np.sin(a*11-height*.014)*.6)*weight*ripples
        return p+xyz(f*np.sin(a), 0, f*np.cos(a))

    m.lathe(np.stack((y, width, depth, y*0, z), axis=1), color, kind, n, warp=fold)

    def at(x, h, lift=0., back_panel=False):
        w = np.interp(h, y, width)
        d = np.interp(h, y, depth)
        offset = d*np.sqrt(np.maximum(0, 1-(x/w)**2))+lift
        return xyz(x, h, np.interp(h, y, z)+(-offset if back_panel else offset))
    return at


def ribbon(m, points, width, color, kind, across=X):
    """Width is perpendicular to the length in the plane of the cloth."""
    p = np.asarray(points)
    d = np.asarray(across)*np.asarray(width).reshape(-1, 1)*.5
    m.grid(np.stack((p-d, p+d), axis=1), color, kind)


def skirt(m):
    # A full, weighted skirt, with flatter pleats under the apron.
    def drape(a, y, extra=0):
        k = (1100-y)/1000
        wave = np.sin(a*24+.64*np.cos(6*a)+2*k)
        fold = (np.cos(a*13-1.6*k)*.83 + wave*.47)*(6+9*k)
        flare = np.interp(y, [92, 159, 560, 837, 927, 1055, 1116], [329, 328, 274, 227, 215, 171, 146])
        w = flare+fold+extra
        z = flare*.77+fold+extra
        return xyz(w*np.sin(a), y+(9*wave+6*np.cos(5*a))*k, z*np.cos(a)+14)

    angles = np.linspace(0, tau, 97)[None, :]
    steps = np.linspace(102, 1112, 20)[:, None]
    m.grid(drape(angles, steps), MOSS, WOOL, wrap=True)
    m.grid(drape(angles, np.array([[126], [163]]), 5), PINE, BRAID, wrap=True)
    for y in [113, 170]:
        m.tube(drape(angles[0], y, 5), 3, 'e2b55b', WOOL, 5, loop=True)
    a = np.linspace(-1., 1., 45)[None, :]
    h = np.linspace(336, 1110, 21)[:, None]

    def apron(angle, height):
        return drape(angle*(.79+.18*smooth(722, 1110, height)), height+28*angle**2, 13)

    m.grid(apron(a, h), 'f1cb85', LINEN)
    for side in SIDES:
        m.tube(apron(side, h[:, 0]), 3.2, CREAM, WOOL)
    for lower, upper in [(353, 363), (376, 421), (436, 446)]:
        m.grid(apron(a, np.array([[lower], [upper]]))+Z*3, MADDER, BRAID)
    for i in range(-3, 4):
        rose(m, apron(i*.25, 475)+Z*4, 17, MADDER, GOLD)


def kirtle(m):
    skirt(m)
    # Natural waist, curved shoulder line and a linen inset above the lacing.
    at = bodice(m, [(1032, 144, 125, 95), (1090, 150, 131, 92), (1150, 147, 146, 101),
                    (1180, 148, 147, 101), (1222, 157, 157, 106), (1270, 169, 174, 113),
                    (1311, 175, 181, 120), (1354, 180, 170, 124), (1400, 183, 142, 122),
                    (1450, 179, 105, 114), (1473, 168, 87, 104), (1490, 127, 67, 95),
                    (1510, 88, 49, 80), (1524, 55, 34, 65)], FLAX, LINEN, ripples=3.7)
    a = np.linspace(-pi, pi, 65)[None, :]
    h = np.linspace(0., 1., 15)[:, None]
    hem = 1326+107*(1-np.maximum(np.cos(a), 0)**4)
    y = 1059+(hem-1059)*h
    radius = np.interp(y, [1059, 1140, 1200, 1278, 1320, 1434], [169, 150, 155, 175, 181, 186])
    depth = np.interp(y, [1059, 1140, 1200, 1278, 1320, 1434], [147, 139, 140, 154, 161, 133])
    offset = np.interp(y, [1059, 1140, 1200, 1278, 1320, 1434], [13, 19, 20, 31, 31, 4])
    surface = xyz(radius*np.sin(a), y, depth*np.cos(a)+offset)
    surface[0, :, ::2] *= .83
    m.grid(surface, MOSS, DAMASK, wrap=True, uv=(a*159, y))
    m.tube(surface[-1], 6, PINE, WOOL, 9, loop=True)
    m.tube(surface[-1]+Y*3+Z*3, 2.8, GOLD, BRAID, loop=True)

    centreline = y[:, 32], (depth+offset)[:, 32]

    def bound(x, height, lift=0):
        # The laced centre panel follows the cut of the dress.
        return xyz(x, height, np.interp(height, *centreline)-x*x/380+lift)

    # Cut the straps from the neckline curve. Piping ends exactly at the seam.
    for sign in SIDES:
        side = np.linspace(-1., 1., 7)
        chest = surface[-1, 32:49]
        edge = np.stack([np.interp(115+26*side, chest[:, 0], axis) for axis in chest.T], axis=1)
        profile = [(115, 1452, 89), (118, 1489, 49), (118, 1503, 9), (116, 1498, -39),
                   (112, 1476, -85), (112, 1430, -108), (115, 1400, -100)]
        tangent = np.array([[.97, -.1, -.4], [1, -.15, -.26], [1, -.23, 0],
                            [1, -.2, .28], [.9, -.06, .49], [.91, 0, .5], [.91, 0, .5]])
        wide = np.array(profile)[:, None]+tangent[:, None]*side[None, :, None]*27
        back = surface[-1, 64:48:-1]
        wide[-1] = np.stack([np.interp(115+26*side, back[:, 0], axis) for axis in back.T], axis=1)
        strap = np.vstack((edge[None], wide))
        strap[:, :, 2] += np.linspace(3, -3, len(strap))[:, None]*(1-side*side)
        strap[:, :, 0] *= sign
        m.grid(strap, MOSS, BRAID, flip=sign<0)
        for k in (0, -1):
            m.tube(strap[:, k], 3.2, PINE, VELVET)
        m.oval(strap[-1, 3]-Z*4, (7, 7, 5), GOLD, BRASS)
        with m.at((sign*114, 1376, 133), ry(sign*31)):
            rose(m, (0, 0, 0), 16, GOLD, MADDER)

    y = np.linspace(1123, 1324, 16)[:, None]
    x = np.linspace(-1., 1., 7)[None, :]*(29+(y-1123)*.10)
    m.grid(bound(x, y, 4), PINE, VELVET)
    for sign in SIDES:
        l = x[:, 0]*sign
        m.tube(bound(l, y[:, 0], 5), 3.5, '8cb079', WOOL)
        m.tube(bound(l*1.14, y[:, 0], 5), 1.7, GOLD, WOOL)
        for i in range(6):
            height = 1140+31*i
            start = bound(sign*(31+3*i), height, 7)
            m.ring(start, 5.2, 1.8, GOLD, BRASS, 10, 5, rx(90))
            if i < 5:
                end = bound(-sign*(34+3*i), height+31, 7)
                m.tube(bezier([start, (start+end)*.5+Z*(18+sign*5), end], 5), 2., 'f4c985', ROPE)
    # Smocked collar. A small drop pendant hangs clear of the linen.
    def smock(p, angle, height):
        f = 3.1*np.cos(26*angle+height*.011)
        return p+xyz(f*np.sin(angle), f*.4, f*np.cos(angle))

    m.lathe([(1483, 110, 87, 0, -11), (1500, 105, 88, 0, -13), (1518, 87, 74, 0, -16),
             (1533, 90, 79, 0, -16), (1537, 85, 75, 0, -16), (1531, 55, 55, 0, -17)],
            CREAM, LINEN, 78, warp=smock)
    m.ring((0, 1517, -16), (91, 1, 78), 4, MADDER, BRAID, 36)
    for s in SIDES:
        t = np.linspace(0, 1, 17)
        m.tube(at(s*92*t, 1398+100*t**1.4, 6-10*t**10), 2.4, BRONZE, BRASS)
    p = at(0, 1390, 9)
    m.oval(p, (18, 24, 6), GOLD, BRASS, 16)
    m.oval(p+Z*5, (13, 18, 7), 'bb3724', GLAZE, 16)
    m.ring(p+Z*8, (13, 1, 18), 1.6, BRONZE, BRASS, 16, 6, rx(90))
    belt(m, False)
    # Linen apron ties, gathered at the small of the back.
    with m.at((0, 1097, -132)):
        m.oval((0, 0, -12), (31, 26, 22), 'e5bf84', LINEN)
        for s in SIDES:
            t = np.linspace(0, 1, 26)[:, None]
            u = np.linspace(-1., 1., 5)[None, :]
            loop = xyz(s*(11+99*np.sin(pi*t)),
                       6+(14+9*t)*u+15*np.sin(t*pi*1.6)+14*t,
                       -22-21*np.sin(2*t*pi)+9*u*np.sin(3*t)+17*np.sin(t*pi))
            m.grid(loop, CREAM, LINEN, flip=s>0)
            for k in (0, -1):
                m.tube(loop[:, k], 2, 'c38746', STITCH, 5)
            length = t*(185+23*s)
            path = xyz(s*(10+70*t+21*np.sin(t*pi)), -length+u*t*7,
                       -21-28*t-17*np.sin(pi*t)+8*np.sin(3*t*pi+u))
            path[..., 0] += 21*u
            m.grid(path, 'f2cb8d', LINEN)
            for k in (0, -1):
                m.tube(path[:, k], 2.2, 'c17834', STITCH, 5)


def belt(m, man):
    x, w, z, y = (213, 163, 30, 1060) if man else (169, 147, 18, 1102)
    band = HIDE if man else 'b8422d'
    with m.at((0, y, z)):
        m.lathe([(-27, x-27, w-25), (-28, x-4, w-4), (-24, x, w),
                 (24, x, w), (27, x-3, w-3), (27, x-26, w-24)],
                band, LEATHER if man else VELVET, 40)
        for h in [-22, 21]:
            m.ring((0, h, 0), (x, 1, w), 2.4, 'ddb26c', STITCH, 40, 5)
        if man:
            m.box((0, 0, w+2), (89, 61, 8), DARK, LEATHER, 3)
            for s in SIDES:
                m.box((0, s*26, w+9), (80, 8, 8), GOLD, BRASS, 2)
                m.box((s*36, 0, w+9), (8, 56, 8), GOLD, BRASS, 2)
            m.box((-13, 0, w+10), (53, 6, 8), BRONZE, BRASS, 2)
            for i in range(3):
                a = .37+i*.15
                m.oval((x*np.sin(a), 0, w*np.cos(a)), 5, DARK, METAL, 8, 4)
        else:
            rose(m, (0, 0, w+5), 27, GOLD, MADDER)
    # A cinched work purse with a brass stud, hanging clear of the sleeve.
    with m.at(((1 if man else -1)*x*.73, y-92, z+.8*w), ry(31 if man else -31)):
        m.box((0, 66, -4), (39, 97, 13), DARK, LEATHER, 4)
        m.lathe([(-75, 0, 0), (-68, 51, 35), (-49, 74, 47), (-16, 77, 51),
                 (16, 72, 48), (35, 57, 36), (46, 45, 28), (70, 63, 34), (71, 0, 0)],
                '964626' if man else HIDE, LEATHER, 18)
        m.ring((0, 45, 0), (47, 1, 29), 5, DARK, LEATHER)
        m.oval((0, 45, 33), 10, GOLD, BRASS)
        for sign in SIDES:
            m.tube([(0, 44, 35), (sign*15, 17, 52), (sign*21, -17, 57),
                    (sign*27, -31, 56)], 3, GOLD, ROPE)
    if man:
        with m.at((-147, y+5, z+w*.76), ry(-35) @ rz(9)):
            shears(m, .84)
            m.box((0, -9, 14), (56, 40, 9), HIDE, LEATHER, 3)
            m.oval((0, -9, 18), 6, GOLD, BRASS)


def spool(m, dye):
    # The thread follows a helix between two wooden flanges.
    m.lathe([(0, 0), (0, 45), (8, 48), (15, 42), (16, 23), (111, 23),
             (113, 45), (118, 47), (127, 44), (127, 12), (121, 10), (94, 10), (94, 0)],
            'a36535', WOOD, 16)
    m.lathe([(15, 30), (19, 37), (47, 42), (85, 39), (110, 36), (113, 27)], dye, WOOL, 16)
    t = np.linspace(0, 1, 84)
    a = tau*t*6
    radius = np.interp(t, [0, .28, .72, 1], [38, 42, 40, 37])
    m.tube(xyz(radius*np.sin(a), t*84+21, radius*np.cos(a)), 3., tint(dye, 1.24), STITCH, 4)
    m.ring((0, 127, 0), 16, 2, GOLD, BRASS, 13, 4)


def shears(m, size=1.):
    with m.at(basis=np.eye(3)*size):
        for s in SIDES:
            with m.at((0, 0, 3*s), rz(-s*5)):
                m.ring((s*22, 75, 0), (20, 1, 28), 5, GOLD, BRASS, 18, 8, rx(90))
                m.tube([(s*19, 50, 0), (s*5, 28, 0), (0, 0, 0)], 6, BRONZE, BRASS)
                m.lathe([(-121, 1, 1, -8*s, 0), (-67, 7, 3, -6*s, 0), (-8, 11, 3, 0, 0),
                         (7, 9, 3, 0, 0), (13, 3, 1, 0, 0)], 'a9a9a0', METAL, 6)
        m.oval((0, 0, 5), (8, 8, 6), BRONZE, BRASS)


def collar(m):
    # A continuous linen turn-down. The longer points lie over the tape.
    edge = np.array([(0, 1475, 127), (27, 1462, 137), (54, 1422, 154),
                     (76, 1398, 160), (95, 1375, 160), (111, 1375, 153),
                     (125, 1398, 146), (140, 1438, 127), (161, 1475, 90),
                     (168, 1491, 49), (169, 1496, 8), (158, 1496, -55),
                     (129, 1489, -94), (91, 1476, -114), (55, 1468, -122),
                     (24, 1461, -127), (0, 1459, -128)])
    angle = np.radians([0, 9, 17, 26, 34, 41, 49, 56, 68, 79, 91, 111, 127, 141, 156, 169, 180])
    slope = np.maximum(0., np.cos(angle))
    neck = xyz(104*np.sin(angle), 1558-47*slope**3, 91*np.cos(angle)-1)
    t = np.linspace(0, 1, 13)[:, None, None]
    fold = 4+2.6*np.cos(11*angle)
    lift = xyz(np.sin(angle)*fold, 7+4*np.sin(7*angle), np.cos(angle)*(9+fold))
    shape = edge*(1-t)+neck*t+lift*np.sin(t*pi)
    for sign in SIDES:
        side = shape*[sign, 1, 1]
        m.grid(side, CREAM, LINEN, flip=sign<0)
        m.tube(side[0], 3.2, FLAX, LINEN)
        m.tube(side[1]+xyz(sign*np.sin(angle), .1, np.cos(angle)), 1.15,
               'b9936e', STITCH, 5)
    m.lathe([(1466, 118, 100, 0, 0), (1500, 112, 91, 0, 0), (1556, 101, 87, 0, -1),
             (1562, 101, 87, 0, -1), (1562, 90, 75, 0, -1), (1557, 67, 58, 0, -1)],
            CREAM, LINEN, 36)


def doublet(m):
    at = bodice(m, [(778, 251, 174, 166), (820, 245, 180, 161), (940, 224, 172, 142),
                    (1025, 206, 182, 120), (1060, 206, 182, 119), (1098, 205, 182, 119),
                    (1155, 199, 177, 118), (1224, 201, 168, 126), (1270, 210, 170, 130),
                    (1320, 218, 180, 136), (1363, 222, 171, 139), (1416, 222, 146, 136),
                    (1450, 214, 116, 121), (1488, 198, 93, 112), (1504, 160, 83, 106),
                    (1517, 103, 73, 99), (1524, 56, 48, 73)], WINE, DAMASK, ripples=2.)
    for y, rad in [(791, 250), (810, 249)]:
        m.ring((0, y, 5), (rad, 1, 172), 3., 'd89145', BRAID, 48)

    # Bound placket and button loops.
    h = np.linspace(815, 1460, 32)
    ribbon(m, at(0, h, 4), 54, PLUM, VELVET)
    for s in SIDES:
        m.tube(at(s*24, h, 5), 2.6, 'e2ab63', STITCH)
        t = np.linspace(0, 1, 25)
        path = at(s*(94+39*t**3), 1103+t*375, 4)
        m.tube(path, 3.5, '5b1525', WOOL)
        m.tube(path+s*X*6, 1.5, BRONZE, STITCH)
        # Velvet turnbacks with raised gilded piping at the armscye.
        section = np.array([(151, 1278, 95), (151, 1318, 140), (155, 1376, 132),
                            (157, 1441, 101), (155, 1475, 80), (154, 1496, 56),
                            (154, 1509, 0), (154, 1502, -53), (151, 1471, -92),
                            (151, 1419, -107), (151, 1353, -110), (147, 1300, -73)])*[s, 1, 1]
        edge = xyz(.88, 0, np.linspace(-.48, .48, len(section))*s)
        ribbon(m, section, 40, PLUM, VELVET, edge)
        for offset in SIDES:
            m.tube(section+edge*(offset*20), 2.7, BRONZE, BRAID)
        m.oval(section[1]+Z*3, (11, 11, 6), BRONZE, BRASS)
    # Princess seams at the back pick up the placket's raised piping.
    for sign in SIDES:
        t = np.linspace(0, 1, 43)
        path = at(sign*(118-46*np.sin(t*pi)), 815+t*637, 4, back_panel=True)
        m.tube(path, 3.4, PLUM, VELVET)
        m.tube(path+X*sign*6, 1.7, BRONZE, STITCH)
    for y in [841, 899, 957, 1114, 1163, 1212, 1261, 1310, 1359, 1408]:
        t = np.linspace(-1, 1, 11)
        m.tube(at(7+25*t*t, y+t*9, 7), 2.6, 'c88149', WOOL)
        centre = at(0, y, 11)
        m.oval(centre, (13, 13, 9), 'dc9e46', BRASS)
        m.ring(centre+Z*6, 9, 1.35, GOLD, BRASS, 14, 5, rx(90))
        m.oval(centre+Z*8, 4, 'f2d989', BRASS, 8, 4)

    collar(m)
    for sign in SIDES:
        # The two ends of his marked cloth measure hang to different lengths.
        t = np.linspace(0, 1, 32)
        h = 1511-t*(359+54*sign)
        # Run beneath the collar, clear of the doublet's folds.
        x = sign*(101-10*np.sin(t*pi)+4*np.sin(t*7)+5*t**2)
        path = at(x, h, 9+3*np.sin(t*9))
        path[:, 2] += np.interp(h, [1080, 1355, 1380, 1392, 1420, 1440, 1500],
                                [0, 0, -6, -21, -32, -40, -59])
        across = xyz(.88, 0, -sign*.54)
        ribbon(m, path[::-1], 30, 'ecc572', SCALE, across)
        m.tube(path+across*15, 1.15, CREAM, LINEN, 5)
        m.tube(path-across*15, 1.15, CREAM, LINEN, 5)
        m.box(path[-1], (33, 12, 4), BRONZE, BRASS, 1.4, ry(sign*31))
    belt(m, True)


def grocer(m):
    with m.at(skin=trunk):
        kirtle(m)
    sleeves(m, False)
    shoes(m, False)
    hairband(m)
    # Rest a small red apple between the thumb and curved fingers.
    with m.at((251, 774, 47), ry(-24) @ rz(90) @ ry(-67) * .68, skin='LeftHand'):
        orchard(m, 'apple', 0)


def tailor(m):
    with m.at(skin=trunk):
        doublet(m)
    sleeves(m, True)
    shoes(m, True)
    cap(m)
    # A silk bobbin on a turned handle, centred on the hand's grip.
    with m.at((-291, 779, 64), rx(90), skin='RightHand'):
        m.lathe([(-91, 0), (-86, 21), (-72, 22), (-61, 15),
                 (55, 16), (66, 23), (70, 13)], HIDE, WOOD, 16)
        m.ring((0, -72, 0), 22, 3, GOLD, BRASS, 14, 6)
        with m.at((0, 62, 0), np.eye(3)*.84):
            spool(m, '158a8a')


def feather(m, path, width, colors):
    # Notched edges and swept barbs fan out along a curved quill.
    shaft = bezier(path, 58)
    t = np.linspace(0, 1, len(shaft))
    tangent = unit(np.gradient(shaft, axis=0))
    side = unit(np.cross(tangent, Z))
    for sign, dye in zip(SIDES, colors):
        w = width*np.maximum(0, np.sin(pi*smooth(.115, 1, t)))**.58
        w *= 1+.08*sign+.044*np.cos(23*t)+.06*np.cos(231*t)
        w[[15, 16, 29, 46, 47]] *= [.36, .72, .43, .69, .34] if sign<0 else [.92, .91, .69, .98, .83]
        if sign>0:
            w[[21, 33, 38]] *= [.56, .26, .71]
        vane = shaft+(sign*side+.69*tangent-Z*.29)*w[:, None]
        mid = shaft*.59+vane*.41+Z*2.
        pattern = .91+.097*np.sin(t*268.)+.087*np.cos(t*46.)-.19*smooth(.89, 1., t)
        pigment = tint(dye, pattern[:, None]*[.63, 1.1, .95])
        m.grid(np.stack((shaft, mid, vane), axis=1), pigment, LINEN, flip=sign<0)
        for i in range(10, 55, 3):
            m.tube([shaft[i]+Z, mid[i]+Z, vane[i]], [1.06, .71, .33],
                   tint(dye,1.3), STITCH, 4)
    m.tube(shaft, np.linspace(3.2, .5, len(t)), GOLD, WOOL)


def cap(m):
    # A soft, slouching flat cap. The band clears the brows even on the nod.
    def gather(p, a, h):
        run = smooth(1756, 1784, h)*smooth(1875, 1820, h)
        ripple = np.sin(12*a+.013*h) + .5*np.cos(7*a-.01*h)
        p += xyz(4*run*ripple*np.sin(a), -p[..., 0]*.059+run*5*np.sin(a*3),
                 5*run*ripple*np.cos(a))
        return p

    with m.at((0, 76, 8), np.diag([.927, .955, 1]), skin='Head'):
        m.lathe([(1723, 70, 91, 0, 0), (1720, 93, 113, 0, 0), (1725, 100, 121, 0, 0),
                 (1750, 106, 125, 0, 0), (1764, 108, 126, 0, 0),
                 (1768, 92, 113, 0, 0)], PLUM, VELVET, 48, warp=gather)
        m.lathe([(1750, 102, 119, 0, 0), (1761, 120, 132, 9, 0), (1757, 132, 138, 19, -4),
                 (1767, 144, 143, 28, -8), (1789, 149, 144, 29, -9),
                 (1810, 144, 140, 27, -8), (1830, 124, 120, 23, -8),
                 (1845, 90, 86, 13, -9), (1852, 45, 50, 7, -11), (1855, 0, 0, 5, -12)],
                WINE, VELVET, 54, warp=gather)
        for h, dx, dz in [(1728, 102, 122), (1752, 107, 126)]:
            m.ring((0, h, 0), (dx, 1, dz), 2.5, 'e2ae61', BRAID, 48, 6, rz(-3.4))
        m.lathe([(1735, 105, 124), (1747, 108, 126)], 'a13e37', BRAID, 48, warp=gather)
        m.oval((6, 1854, -11), (15, 7, 15), MADDER, WOOL)
        with m.at((-78, 1748, 86), ry(-40)):
            feather(m, [(0, 0, -6), (-38, 72, -9), (-114, 132, 9), (-179, 87, -13)],
                    22, ['17514f', '25726b'])
            feather(m, [(0, 0, 0), (-42, 133, 34), (-131, 215, 37), (-202, 156, -9)],
                    27, ['d3a25c', 'f7dda4'])
            m.oval((0, 0, 3), (18, 18, 7), GOLD, BRASS, 14)
            m.ring((0, 0, 9), 14, 2, BRONZE, BRASS, 16, 5, rx(90))
            m.oval((0, 0, 10), (10, 10, 6), MOSS, GLAZE)
        # Fine wire frames and a raised bridge clear the cheeks and brows.
        m.tube(bezier([(-12, 1678, 123), (-8, 1691, 128), (8, 1691, 128),
                       (12, 1678, 123)]), 1.55, GOLD, BRASS)
        for s in SIDES:
            with m.at((37*s, 1679, 112), ry(23*s) @ rx(8)):
                m.ring((0, 0, 0), (28, 1, 23), 1.45, GOLD, BRASS, 32, 6, rx(90))
                m.oval((s*28, 0, 0), 3.2, GOLD, BRASS, 8, 5)
                m.oval((s*28, 0, 2), 1.6, DARK, METAL, 8, 4)
            m.tube(bezier([(s*62, 1679, 101), (s*80, 1681, 93), (s*84, 1692, 11),
                           (s*78, 1653, -31)]), 1.45, BRONZE, METAL)


def hairband(m):
    with m.at(skin='Head'):
        # The wide edge of a folded scarf crosses the crown in front of the bun.
        arch = np.array([(0, 1830, 25), (27, 1829, 25), (49, 1824, 23), (69, 1813, 21),
                         (83, 1801, 19), (93, 1781, 17), (98, 1756, 15), (99, 1736, 12),
                         (96, 1718, 8), (90, 1705, 5), (79, 1690, 1), (65, 1672, -2)])
        points = np.vstack((arch[:0:-1]*[-1, 1, 1], arch))
        edge = xyz(-.11*points[:, 0]/100, -.31, 1.)
        for s in SIDES:
            m.tube(points+edge*s*15, 2.75, 'edae49', STITCH)
        ribbon(m, points, 31, MOSS, BRAID, edge)
        with m.at((87, 1787, 34), ry(41) @ rz(-32)):
            for i, t in enumerate([-83, -62, -23, 12, 53, 80]):
                with m.at(basis=rz(t)):
                    m.oval((0, 20, -4), (7, 22, 3), MINT if i%2 else PINE, WOOL, 8, 4)
            rose(m, (0, 0, 7), 23, MADDER, GOLD)
            rose(m, (19, -13, 3), 13, CREAM, BRONZE)
            rose(m, (-21, -4, 6), 11, GOLD, MADDER)
        for s in SIDES:
            with m.at((s*74, 1646, 10), ry(s*48)):
                m.oval((0, 1, 0), 5., GOLD, BRASS, 8, 5)
                m.ring((0, -9, 0), (8, 1, 12), 1.5, GOLD, BRASS, 12, 5, rx(90))
                m.lathe([(-38, 0), (-35, 5), (-31, 6), (-23, 3), (-20, 0)], 'e9792c', GLAZE, 10)
                m.ring((0, -25, 0), 4, 1., GOLD, BRASS, 10, 4)
