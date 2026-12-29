"""Linen windings, a stretcher and cut stones, from the funeral road."""
from math import sin, cos, pi, tau
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, LINEN, WOOL, LEATHER, BRASS, METAL, ROPE, LEAF,
                  rx, ry, rz, orient, xyz, tint, bezier, unit)
from craft import (GOLD, BRONZE, IRON, STEEL, SOOT, OAK, WALNUT, DARK, PINE, HORN, STONE,
                   WINE, rivet, candle, strip)
from houses import (ASH, CHAR, BURNT, BEAM, IRONWOOD, BOARD, CHALK, MORTAR, crack)

WINDING, TWINE, GRIT = 'baad96', '70523c', '47332a'


def shroud(m):
    # Foot to crown. Cold folds run diagonally into the binding cords.
    keys = [(-921,4,4,121),(-892,118,86,121),(-823,182,127,129),(-745,147,94,99),
            (-658,131,84,86),(-532,166,123,128),(-392,181,137,141),(-286,169,112,118),
            (-204,178,132,132),(-106,217,158,158),(64,258,164,168),(117,228,147,148),
            (222,247,155,157),(367,269,173,176),(446,288,161,167),(523,269,143,147),
            (579,167,119,124),(612,124,99,111),(692,118,116,124),(728,113,137,137),
            (774,102,124,133),(837,96,102,124),(893,54,51,119),(908,3,3,111)]
    h = np.linspace(-921,908,113)[:,None]
    angle = np.linspace(0,tau,49)
    q = np.array(keys)
    w,r,mid = (np.interp(h,q[:,0],q[:,j]) for j in [1,2,3])
    fold = 4*np.sin(h*.038+4*angle)+5*np.sin(angle*14+.011*h)+2.5*np.sin(angle*21-.034*h)
    folds = fold * np.clip(w/48.,0,1)
    x = (w+folds)*np.sin(angle)
    y = np.maximum(1,mid+(r+folds)*np.cos(angle))
    drift = np.sin(h*.004)*18
    m.grid(xyz(x+drift,y,h),WINDING,LINEN,wrap=True)
    for i in (0,-1):
        m.oval((drift[i,0],mid[i,0],h[i,0]),(8,9,2),WINDING,LINEN,8,4)
    line = []
    for i in range(len(h)):
        j = int(round(4+3*sin(.008*h[i,0])))
        line.append((x[i,j]+drift[i,0],y[i,j]+2,h[i,0]))
    m.tube(line,3.8,'96836c',LINEN,5)
    for z in (-658,-286,117,612):
        j = int(np.argmin(abs(h[:,0]-z)))
        for d in (-8,7):
            a = angle[:-1]
            m.tube(xyz((w[j,0]+9)*np.sin(a)+drift[j,0],
                       mid[j,0]+(r[j,0]+9)*np.cos(a),z+d+8*np.sin(2*a)),8,TWINE,ROPE,6,loop=True)
        with m.at((drift[j,0],mid[j,0]+r[j,0]+12,z)):
            m.oval((0,0,0),(24,15,20),TWINE,ROPE,8)
            m.tube(bezier([(0,3,-2),(71,9,36),(105,-47,63)],9),7,TWINE,ROPE,6)
            m.tube(bezier([(1,3,1),(-63,15,-42),(-114,-45,-95)],9),6,TWINE,ROPE,6)


def bier(m):
    # Low litter. Surface of canvas sits 285 mm above the ground.
    for s in SIDES:
        with m.at((s*441,243,0),rx(90)):
            m.lathe([(-1311,0),(-1311,33),(1311,33),(1311,0)],OAK,WOOD,11)
            for v in SIDES:
                strip(m,(0,v*911,0),45,121,IRON,METAL)
                for j in range(9):
                    m.ring((0,v*(1107+j*19),0),33,9,DARK,LEATHER,10,5)
        m.box((0,176,s*843),(1020,87,101),BEAM,WOOD,10)
        for t in SIDES:
            m.box((t*353,89,s*841),(119,182,105),WALNUT,WOOD,8)
    m.box((0,257,0),(884,56,1911),'948261',LINEN,17,cuts=6)
    for i in range(9):
        m.box(((i-4)*89,221,0),(77,51,1957),BOARD,WOOD,6)
    for s in SIDES:
        for i in range(23):
            m.box((s*431,266,(i-11)*83),(121,76,71),WINDING,LINEN,22)


def mound(m):
    rng = np.random.default_rng(576)
    def warp(p,a,y):
        p[:,:,0]+=np.sin(a*7+y*.018)*31
        p[:,:,2]+=np.cos(a*11)*33+np.sin(.027*y)*24
        p[:,:,1]+=np.cos(a*8)*11+np.sin(a*11+y*.04)*16
        return p
    m.lathe([(-85,536,1015),(12,506,992),(74,429,854),(148,302,659),
             (194,168,432),(211,0,0)],GRIT,STONE,48,warp=warp)
    for i in range(126):
        x,z = rng.uniform(-491,491),rng.uniform(-898,899)
        r = (x/487)**2+(z/932)**2
        y = max(-17,186-225*r)
        w = rng.uniform(27,88)
        m.oval((x,y,z),(w,w*.62,w*1.13),tint(GRIT,rng.uniform(.78,1.56)),STONE,6,4,ry(i*91))
    for k in range(24):
        a = k*tau/24
        w = rng.uniform(39,81)
        m.oval((549*sin(a),14,1042*cos(a)),(w,w*.82,w*.96),
               tint(ASH,rng.uniform(.69,1.12)),STONE,7,5,ry(53*k))


def memorial(m):
    # Marble slab for the grave with the fresh flowers. The front is +Z.
    m.box((0,51,0),(1021,199,521),ASH,STONE,21)
    m.box((0,183,0),(904,91,468),CHALK,STONE,12)
    m.box((0,649,0),(769,956,279),CHALK,STONE,31,cuts=4)
    m.box((0,658,151),(562,644,57),'827264',STONE,17)
    m.box((0,683,189),(497,251,48),IRON,METAL,12)
    for s in SIDES:
        for t in SIDES:
            rivet(m,(s*219,681+t*88,216),11,BRONZE)
        with m.at((s*349,0,0)):
            m.lathe([(184,92),(262,102),(323,65),(956,62),(1021,96),(1097,105)],
                    ASH,STONE,10)
        m.oval((0,1106,0),(419,376,121),CHALK,STONE,20,10)
    m.box((0,1051,0),(951,146,416),ASH,STONE,19)
    for r in (148,199):
        m.ring((0,1281,124),r,17,IRON,METAL,24,7,rx(90))
    for i in range(12):
        with m.at((0,1281,138),rz(i*30)):
            m.oval((0,114,0),(26,99,22),BRONZE,BRASS,8,4)
    m.oval((0,1281,162),(48,49,18),GOLD,BRASS,10,6)
    with m.at((0,397,198)):
        m.ring((0,0,0),81,9,BRONZE,BRASS,21,5,rx(90))
        m.box((0,-4,0),(17,196,14),BRONZE,BRASS)
        m.box((0,18,0),(123,16,16),BRONZE,BRASS)


def waycross(m):
    m.box((0,639,0),(128,1502,112),BEAM,WOOD,6)
    m.box((0,1017,37),(827,113,123),BOARD,WOOD,6)
    m.box((0,677,103),(513,203,41),BOARD,WOOD,3,rz(6))
    for i in range(3):
        m.bar((-92,1114+i*21,107),(86,898+i*21,107),18,TWINE,ROPE)
        m.bar((86,1114+i*21,109),(-92,898+i*21,109),18,TWINE,ROPE)
    for y in (628,723):
        rivet(m,(0,y,131),16,IRON)


def marker(m):
    m.box((0,51,0),(833,197,412),MORTAR,STONE,17)
    m.box((0,571,0),(584,918,194),ASH,STONE,36)
    m.oval((0,968,0),(296,265,90),ASH,STONE,16,7)
    m.box((0,578,99),(412,477,47),MORTAR,STONE,13)
    for i in range(5):
        m.box((0,472+47*i,122),(291-i*23,12,16),ASH,STONE,4)
    m.box((0,989,109),(57,312,71),CHALK,STONE,6)
    m.box((0,1025,109),(231,55,71),CHALK,STONE,6)
    crack(m,np.random.default_rng(483),(205,782,101),338)


def wreath(m):
    rng = np.random.default_rng(434)
    for i in range(16):
        with m.at(basis=ry(i*22.5)):
            col = tint('42512b',rng.uniform(.61,1.31))
            m.tube([(-64,0,156),(0,9,173),(66,0,161)],11,col,LEAF,5)
            for s in SIDES:
                m.oval((37,11,166+27*s),(71,7,27),col,LEAF,9,4,ry(-36*s))
            center = (0,29,181)
            with m.at(center,rx(rng.uniform(-25,25))):
                for j in range(6):
                    with m.at(basis=ry(j*60)):
                        m.oval((0,12,21),(14,7,23),
                               'fff2d6' if i%3 else 'a62f31',LEAF,7,4,rx(-27))
                m.oval((0,16,0),(14,14,14),GOLD,LEAF,7,4)
    with m.at((0,-5,0)):
        candle(m,107,25)


def spade(m):
    m.box((0,166,0),(209,289,47),IRON,METAL,23)
    m.oval((0,84,0),(104,81,18),STEEL,METAL,16,6)
    m.lathe([(144,24),(369,33),(416,24),(1323,19),(1336,0)],WALNUT,WOOD,10)
    for s in SIDES:
        m.bar((0,1234,0),(s*77,1418,0),29,BEAM,WOOD,7)
    m.box((0,1416,0),(202,33,49),BOARD,WOOD,11)


def sexton_cap(m):
    # A sagging wool cap, fulled at the rim and darned over the right ear.
    with m.at((0, 1736, 0), rx(-6) @ rz(-4), skin='Head'):
        cloth, hem = '4c4a43', '654435'

        def sag(p, a, y):
            amt = np.clip((y-39)/76, 0, 1)
            p[:, :, 0] += 5*np.sin(a*7)+37*amt
            p[:, :, 2] += 4*np.cos(a*8)-21*amt
            p[:, :, 1] += 5*np.sin(a*5)-26*amt*np.sin(a)
            return p

        m.lathe([(0,110,115),(43,118,123),(58,133,141),(93,121,127),
                 (112,82,92),(126,47,51),(125,0,0)], cloth, WOOL, 48, warp=sag)
        m.lathe([(-8,107,112),(-4,118,128),(34,117,129),(41,109,117)], hem, LEATHER, 36)
        for h in (1, 34):
            m.ring((0,h,0), (118,1,128), 3.2, DARK, LEATHER, 38, 6)
        for a in range(0,360,9):
            def stitch(t):
                return (119*sin(t),12,129*cos(t))
            m.bar(stitch(a*pi/180), stitch((a+4)*pi/180), 2.8, TWINE, LINEN, 4)
        with m.at((-96,16,75), ry(-54)):
            m.box((0,0,0), (34,38,5), DARK, LEATHER, 2)
            for x in (-9,9):
                m.bar((x,-11,4), (-x,11,4), 2.6, WINDING, LINEN, 5)


def tribute(m):
    # A rushlight and three field poppies lying on the mound.
    m.lathe([(-41, 58), (0, 62), (8, 71), (14, 72), (16, 0)], BRONZE, BRASS, 16)
    with m.at((0, 12, 0)):
        candle(m, 126, 35)
    for i, rot in enumerate([-13, 17, 38]):
        with m.at((0, 8, 134), ry(rot)):
            length = 165 - i*18
            green = tint('51602e', .76 + .19*i)
            m.tube([(-187, 14, -11), (-33, 16, 0), (length, 35, 13)], 3.1, green, LEAF)
            for s in SIDES:
                m.oval((66, 22, 38*s), (55, 7, 17), green, LEAF, 7, 4, ry(-43*s))
            with m.at((length, 36, 13), rx(19 + 17*i)):
                for j in range(5):
                    with m.at(basis=ry(j*72 + i*31)):
                        m.oval((0, 11, 19), (17, 5, 23), 'c52a26', LEAF, 8, 4, rx(-28 + i*6))
                m.oval((0, 10, 0), (11, 10, 11), '291414', LEAF, 8, 5)
    for i in range(-1, 2):
        m.ring((-43+6*i, 16, 2+134), 27, 4, TWINE, ROPE, 9, 4, rz(90))
