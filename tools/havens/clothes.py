"""Outer garments fitted to the fixed townspeople's proportions.

The imported shirt supplies the sleeves and moves with the player's forearm
and elbow correctives. These layers share its bind order at export time.
"""
from math import pi
import numpy as np
from mesh import (Z, SIDES, BRAID, LEATHER, BRASS,
                  smooth, rx, ry, rz,
                  xyz, tint, bezier)
from craft import GOLD, BRONZE, HORN, WALNUT, DARK, ENAMEL, rivet

DYE, STRIPE = 35, 36
LIGHT = 'f7edd1'
BELT = '562e25'
HIDE = '9b512e'


def drape(p):
    """The centre of the split skirt stays near the hips during a stride."""
    x, y, z = p.T
    upper = smooth(953, 1084, y)
    lower = smooth(977, 727, y)
    left = smooth(-65, 65, x)
    return {'Torso': upper, 'Hips': 1-upper-lower,
            'LeftThigh': lower*left, 'RightThigh': lower*(1-left)}


def tailor(female):
    # Height, lateral radius, front and back edges. Positive Z faces the viewer.
    if female:
        shape = [(667, 260, 182, -181), (772, 249, 167, -180), (896, 237, 147, -192),
                 (948, 212, 145, -177), (988, 183, 142, -152), (1055, 177, 154, -133),
                 (1100, 174, 155, -117), (1140, 164, 159, -111), (1180, 164, 163, -100),
                 (1221, 173, 174, -113), (1260, 182, 199, -113), (1310, 186, 212, -124),
                 (1354, 192, 198, -134), (1400, 208, 155, -136), (1435, 236, 121, -135),
                 (1460, 220, 110, -128), (1487, 188, 94, -117), (1516, 141, 80, -100),
                 (1545, 84, 76, -83)]
    else:
        shape = [(699, 244, 188, -170), (790, 231, 173, -163), (900, 221, 165, -153),
                 (965, 207, 165, -136), (1040, 198, 172, -114), (1098, 201, 178, -118),
                 (1150, 197, 172, -120), (1184, 197, 177, -124), (1222, 205, 176, -126),
                 (1275, 214, 178, -132), (1314, 219, 180, -143), (1363, 224, 172, -146),
                 (1405, 243, 145, -143), (1444, 239, 133, -141), (1480, 219, 114, -131),
                 (1500, 180, 95, -118), (1524, 144, 82, -112), (1548, 92, 82, -87)]
    h, w, front, back = np.array(shape).T

    def cloth(a, y, padding=0., folds=True):
        s, c = np.sin(a), np.cos(a)
        width = np.interp(y, h, w)
        f = np.interp(y, h, front)
        b = np.interp(y, h, back)
        r = (f-b)/2
        flare = smooth(996, 669, y)
        seams = smooth(1102, 1060, y) * smooth(1001, 1031, y)
        fold = np.sin(17*a+.008*y)*np.cos(8*a-y*.026)
        if folds:
            padding = padding + 3.8*fold*(1-seams)
            padding += flare * (7*np.cos(23*a + .006*y) + 3*np.cos(31*a-.002*y))
            padding += 3*np.cos(.132*(y+23*np.sin(3*a)))*smooth(1030,1004,y)*smooth(913,981,y)
        z = (r+padding)*c + (f+b)*.5
        z += 13*s*s*c + 5*smooth(.16,.53,c)
        return xyz((width+padding)*s, y, z)

    return cloth


def tunic(m, female, smith=False):
    cloth = tailor(female)
    a = np.linspace(-pi, pi, 61)[None, :]
    hem = 690 if female else 732
    start = hem + 16*np.sin(3*a+.57)**2 + 22*np.cos(2*a)
    y = np.linspace(start, 1542, 40).reshape(-1, a.size)
    m.grid(cloth(a, y), 'ffffff', DYE, wrap=True)
    for h, thickness, kind in [(0, 15, STRIPE), (27, 4, BRAID)]:
        m.grid(cloth(a, np.linspace(0, thickness, 3)[:, None]+start+h, 3), LIGHT, kind, wrap=True)
    # A bias-cut seam under both arms and a front placket with metal buttons.
    for s in SIDES:
        curve = np.linspace(1076, 1452, 28)
        seam = cloth(s*(.55+.21*smooth(1178,1440,curve)), curve, 1)
        m.tube(seam, 2.8, 'b8895a', LEATHER)
    placket = np.linspace(1068, 1472, 25)[:, None]
    m.grid(cloth(np.linspace(-.11,.11,5), placket, 4), 'dfd4ba', STRIPE)
    for h in range(1101, 1451, 43):
        rivet(m, cloth(0, h, 5), 6.7, BRONZE)
    # Broad sash, a working belt, metal tongue and a worn purse at the hip.
    for y0, y1, extra, dye, kind in [(1008, 1093, 6, 'f8eed5', STRIPE),
                                      (1021,1078,12, BELT, LEATHER),
                                      (1024,1027,15, HIDE, LEATHER),
                                      (1072,1075,15, HIDE, LEATHER)]:
        m.grid(cloth(a,np.linspace(y0,y1,6)[:,None],extra,False),dye,kind,wrap=True)
    with m.at(cloth(0,1051,21,False)):
        for s in SIDES:
            m.box((s*34,0,0),(7,67,9),BRONZE,BRASS,2)
            m.box((0,s*31,0),(72,7,9),GOLD,BRASS,2)
        m.box((-1,0,4),(64,5,6),BRONZE,BRASS,2)
        m.box((45,0,-6),(10,60,10),BELT,LEATHER,2)
    for angle in [-2.7,-2.,-1.42,-.95,-.54,.48,.89,1.66,2.4]:
        rivet(m,cloth(angle,1050,13,False),5,BRONZE,ry(angle*180/pi) @ Z)
    with m.at(cloth(1.02,1010,21,False),ry(59)):
        for s in SIDES:
            m.box((s*31,10,0),(12,113,11),HIDE,LEATHER,3,rz(s*6))
        m.lathe([(-91,10,10),(-81,59,36),(-47,65,41),(-26,56,36),
                 (-13,32,28),(0,40,25),(9,35,22),(11,5,4)], WALNUT, LEATHER, 15)
        m.box((0,-34,36),(74,60,18),HIDE,LEATHER,7)
        rivet(m,(0,-50,46),7)
    if smith:
        apron(m, cloth)
    else:
        mantle(m, cloth)


def mantle(m, cloth):
    """Folds of a rolled hood, with a circular brass cloak pin."""
    a = np.linspace(-pi,pi,57)
    t = np.linspace(0,1,16)[:,None]
    low = 1404 - 93*np.cos(a)**6 - 24*np.sin(2*a+.5)
    y = low+(1542-low)*t
    pleat = 30+3.1*np.cos(14*a-3*t)+6*np.sin(16*t-np.sin(5*a))
    p = cloth(a,y,pleat)
    p[...,1] += 13*np.sin(2*a)
    m.grid(p, 'fffbee', STRIPE, wrap=True)
    m.grid(p[:2]+xyz(2*np.sin(a),0,2*np.cos(a)),HORN,BRAID,wrap=True)
    m.tube(p[0],4.7, '68402c',LEATHER,7,loop=True)
    for i in range(3):
        at = p[-1-i*2]
        at = at + xyz(11*np.sin(a), 5*np.sin(4*a+i), 15*np.cos(a))
        m.tube(at, 19-i*.8, tint('fbf6ed',1.-i*.11), STRIPE, 9, loop=True)
    with m.at(p[5,31]+Z*12,ry(15)):
        m.oval((0,0,0),(36,36,11),BRONZE,BRASS,20,7)
        m.ring((0,0,7),29,3.8,GOLD,BRASS,24,7,rx(90))
        m.oval((0,0,9),(20,20,7),'1c544e',ENAMEL,14,7)
        for k in range(5):
            with m.at(basis=rz(k*72)):
                m.box((0,8,17),(5,14,3),GOLD,BRASS,1)


def apron(m, cloth):
    # Smith's leather and shoulder braces. Anchor the lower panel to the thighs.
    a = np.linspace(-.88,.88,23)
    y = np.linspace(739,1391,37)[:,None]
    y = y + 38*a*a
    angles = a*(1.15-.50*smooth(1112,1390,y))
    p = cloth(angles,y,27,False)
    p[...,2] += 5*np.cos(11*a+y*.012)
    m.grid(p,'885037',LEATHER)
    for edge in [p[:,0],p[:,-1],p[0],p[-1]]:
        m.tube(edge,4,'512c22',LEATHER)
    for s in SIDES:
        m.tube(bezier([(s*101,1404,153),(s*144,1558,107),(s*107,1553,-48),
                       (s*96,1420,-140)],20),12,BELT,LEATHER,9)
        rivet(m,p[-1,11+s*9]+4*Z,11)
        rivet(m,p[17,11+s*9]+5*Z,9)
    for i in range(4):
        m.box((-68+i*44,979,206),(33,81,12),DARK,LEATHER,4,rz(-5+i))
        m.oval((-65+i*44,1008,213),(5,6,3),BRONZE,BRASS)


def coat(m):
    with m.at(skin=drape):
        tunic(m,False)


def kirtle(m):
    with m.at(skin=drape):
        tunic(m,True)


def smith(m):
    with m.at(skin=drape):
        tunic(m,False,True)
