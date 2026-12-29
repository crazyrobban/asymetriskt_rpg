"""Refugee camp, handcart and roadside clutter. Reused across the marches."""
from math import sin, cos, pi, tau
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, LINEN, WOOL, LEATHER, BRASS, METAL, ROPE,
                  rx, ry, rz, orient, xyz, tint, bezier)
from craft import (GOLD, BRONZE, IRON, STEEL, SOOT, OAK, WALNUT, DARK, PINE, HORN, STONE,
                   WINE, rivet, lantern, cask, cord, strip)
from houses import (ASH, CHAR, BURNT, BEAM, IRONWOOD, BOARD)
from workshop import hearth

SAIL, TWINE = 'c5b495', 'ab8a66'


def wheel(m, r=529):
    # Axle points along X.
    with m.at(basis=rz(90)):
        for t in range(12):
            with m.at(basis=ry(30*t)):
                m.box((0,0,r*.5),(46,63,r-65),OAK,WOOD,5)
                m.box((0,0,r-54),(r*.516,99,81),WALNUT,WOOD,8)
                for s in SIDES:
                    rivet(m, (0,s*51,r-51),12,IRON,Y*s)
        m.lathe([(-61,r-12),(-57,r),(57,r),(61,r-12)],IRON,METAL,44)
        m.lathe([(-149,0),(-149,82),(-85,113),(85,113),(149,82),(149,0)],BEAM,WOOD,16)
        m.tube([(0,-171,0),(0,171,0)],37,IRON,METAL,10,cap=True)
        for s in SIDES:
            strip(m,(0,95*s,0),110,29,IRON,METAL)


def wagon(m):
    # Floor at 727, clear 1730 across and 2760 along. Low rear board.
    rng = np.random.default_rng(625)
    for z in SIDES:
        m.box((0,524,z*829),(2314,131,112),DARK,WOOD,14)
        for s in SIDES:
            with m.at((s*1128,525,z*829)):
                wheel(m)
    for s in SIDES:
        m.box((s*551,591,0),(112,131,3040),BEAM,WOOD,11)
        m.bar((s*568,577,1249),(s*442,752,2846),87,WALNUT,WOOD,6)
        for i in range(4):
            with m.at((s*(523-4*i),640+i*2,1764+32*i),rx(6.3)):
                m.ring((0,0,0),61,13,TWINE,ROPE,11,5,rx(90))
    m.box((0,724,2603),(1041,81,73),OAK,WOOD,9)
    for i in range(10):
        m.box(((i-4.5)*184,689,0),(181,76,2930),tint(BOARD,rng.uniform(.64,1.05)),WOOD,6,cuts=4)
    for s in SIDES:
        for i in range(3):
            m.box((s*(932+23*i),785+i*128,0),(57,116,3047),
                  tint(BOARD,rng.uniform(.61,.91)),WOOD,6,cuts=5)
        for i in range(4):
            z = -1391+919*i
            m.box((s*1016,951,z),(69,639,94),BEAM,WOOD,9,rz(-s*9))
            for j in range(3):
                rivet(m,(s*(1037+22*j),774+j*128,z),13,IRON,X*s)
            m.box((s*999,725,z),(88,117,99),IRON,METAL,5)
        for j in range(1 if s<0 else 3):
            m.box((0,784+j*128,s*1431),(1814,119,62),WALNUT,WOOD,7)


def marquee(m):

    for s in SIDES:
        with m.at(basis=np.diag([s,1,1])):
            for z in (-2210,2210):
                m.box((2078,992,z),(116,2016,109),BEAM,WOOD,9)
                cord(m,(2065,1924,z),(3044,163,z*1.231),41,14,TWINE)
                m.bar((2972,-89,z*1.192),(3091,373,z*1.237),61,BEAM,WOOD)
                m.bar((0,3096,z),(2136,1873,z),83,BEAM,WOOD)
            z = np.linspace(-2351,2350,59)
            h = np.linspace(0,1,18)[:,None]
            sag = (1-(z/2390)**2)
            v = np.sin(z*.012) + .36*np.sin(z*.033)
            x = h*2246
            roof = xyz(x,3201-h*1322+v*16-89*sag-92*np.sin(h*pi),z)
            m.grid(roof,SAIL,LINEN)
            m.grid(xyz(x,roof[:,:,1]+4,z)[-3:],WINE,WOOL)
            for i in (0,-1):
                m.tube(roof[:,i,:],22,WINE,WOOL,6)
            skirt = xyz(2246+v*14,roof[-1,:,1]-h*171-29*h*np.cos(z*.015),z)
            m.grid(skirt,SAIL,LINEN)
            m.tube(skirt[-1],18,WINE,WOOL,6)
            wall = xyz(2122-75*np.sin(h*pi)+v*27,1920-h*1992,z)
            m.grid(wall,tint(SAIL,.83),LINEN)
            for i in (1,14):
                m.grid((wall+[4,0,0])[i:i+2],WINE,LINEN)
            u = np.linspace(0,1,22)
            for end in SIDES:
                left = (1-h)*2134 if end==1 else 0
                low = left*(1-u)+u*2141
                top = 3246-1355*u
                fold = 34*np.sin(u*31.+4*h)
                panel = xyz(low,h*(top+31)-31,end*(2312+fold))
                m.grid(panel,SAIL,LINEN,flip=end<0)
                m.tube(panel[:,0,:],19,WINE,LINEN,7)
                # Reinforce the sloping entrance and the ridge.
                m.tube(panel[-1],19,TWINE,ROPE,5)
            m.bar((0,0,-2270),(0,3259,-2270),116,BEAM,WOOD)
    m.box((0,3052,0),(129,156,5011),WALNUT,WOOD,11)
    for z in (-2262,2262):
        m.box((0,3193,z),(144,444,144),WALNUT,WOOD,7)
        m.oval((0,3430,z),(107,144,107),BRONZE,BRASS,8,4)
        lantern(m, (0,2521,z),1.2)
        m.tube([(0,2716,z),(0,3079,z)],14,IRON,METAL,6)
    for x in (-1420,1420):
        m.box((x,74,-300),(966,163,2474),'6c503b',LINEN,71)
        m.box((x,181,41),(935,72,1941),WINE if x<0 else '53645f',WOOL,28)
        m.oval((x,226,-1171),(377,117,221),TWINE,LINEN,12,6)
        for i in range(6):
            m.tube([(x+126*i-315,209,-891),(x+126*i-312,218,952)],9,ASH,WOOL,6)


def board_stack(m):
    rng = np.random.default_rng(412)
    for j in range(6):
        for s in SIDES:
            m.box((s*956,j*195+39,0),(124,73,1253),BEAM,WOOD,6)
        for i in range(5):
            m.box((rng.uniform(-98,98),j*195+134,(i-2)*239),
                  (rng.uniform(3158,3477),114,226),tint(BOARD,rng.uniform(.71,1.21)),
                  WOOD,5,ry(rng.uniform(-1,1)),cuts=4)
    for s in SIDES:
        for i in range(3):
            with m.at((616*s+28*i,0,0)):
                m.tube([(0,5,-611),(0,1117,-611),(0,1179,-556),(0,1182,554),
                        (0,1117,619),(0,0,606)],16,TWINE,ROPE,5)


def sack(m, rng):
    colour = tint(SAIL,rng.uniform(.55,.95))
    def warp(p,a,y):
        p[:,:,0]+=np.sin(a*7+y*.004)*18
        p[:,:,2]+=np.cos(a*11)*11+np.sin(.009*y)*19
        p[:,:,1]+=np.cos(a*5)*11*(y>47)
        return p
    m.lathe([(0,0),(0,182),(64,240),(243,286),(492,256),(608,173),(667,52),
             (708,41),(803,116),(785,62),(725,0)],colour,LINEN,32,warp=warp)
    for i in range(3):
        m.ring((0,669+i*13,-6),57,12,DARK,ROPE,12,6)


def supplies(m):
    with m.at((274,0,0)):
        cask(m,.91)
    rng = np.random.default_rng(917)
    with m.at((-300,0,213)):
        sack(m,rng)
    with m.at((-234,0,-298),ry(74)):
        sack(m,rng)
    m.box((1027,304,-136),(772,616,677),WALNUT,WOOD,4)
    for i in range(5):
        m.box((1027,67+i*116,-133),(807,107,713),tint(OAK,rng.uniform(.89,1.19)),WOOD,5)
    for s in SIDES:
        m.box((1027,576,s*338-135),(841,87,64),BEAM,WOOD,6)
        for t in SIDES:
            m.box((1027+t*386,343,s*338-133),(91,721,113),BEAM,WOOD,7)


def hurdles(m):
    rng = np.random.default_rng(544)
    for s in SIDES:
        m.bar((1211*s,-30,225),(1211*s,1527,-187),163,'46372f',WOOD,11)
    for y in (392,1167):
        m.box((0,y,77-(y-563)*.27),(3338,137,123),BEAM,WOOD,9,rx(-14))
    for j in range(-5,6):
        with m.at((283*j+rng.uniform(-53,51),0,415),rz(rng.uniform(-5,5)) @ rx(-14)):
            h = rng.uniform(1514,2221)
            m.lathe([(-202,93),(h-361,89),(h-276,91),(h-269,91),(h,1)],
                    tint(IRONWOOD,rng.uniform(.64,1.21)),WOOD,7)
            m.lathe([(h-270,94),(h,3)],BOARD,WOOD,7)
            if j%2==0:
                for i in range(4):
                    m.ring((0,687+22*i,0),98,13,TWINE,ROPE,8,5)


def firepit(m):
    hearth(m,511)


def logpile(m):
    rng = np.random.default_rng(384)
    for i in range(4):
        for j in range(5-i):
            x = (j-2+.5*i)*407
            with m.at((x,188+338*i,rng.uniform(-81,81)),ry(rng.uniform(-2,2)) @ rx(90)):
                h = rng.uniform(1093,1421)
                m.lathe([(-h,204),(0,203),(h,189)],tint(BEAM,rng.uniform(.77,1.19)),WOOD,12)
                for s in SIDES:
                    m.lathe([(h*s,204),(h*s,0)],IRONWOOD,WOOD,12)
                    m.lathe([(h*s+s,177),(h*s+s,0)],tint(BOARD,rng.uniform(.82,1.27)),WOOD,12)
                    if s==1:
                        for k in range(3):
                            m.ring((0,h+3,0),43+k*39,3,BEAM,WOOD,12,4)


def vigil(m):
    """A wrought lantern standard clamped to the end board of the corpse cart."""
    m.box((0,1328,-1486), (43,1182,47), IRON, METAL, 5)
    for x in SIDES:
        m.bar((0,1117,-1486),(x*243,784,-1486),24,STEEL,METAL)
        for u in (0,243):
            m.box((x*u,784,-1489),(78,78,41),BRONZE,BRASS,8)
            rivet(m, (x*u,784,-1512),19,IRON,-Z)
    for y in (939, 1491, 1832, 1906):
        m.box((0,y,-1486),(65,27,64),BRONZE,BRASS,6)
    m.oval((0,1941,-1486), 36, GOLD, BRASS)
    m.bar((0,1882,-1490),(0,1882,-1081),32,IRON,METAL)
    m.bar((0,1661,-1488),(0,1882,-1242),19,STEEL,METAL)
    m.ring((0,1838,-1134), 47, 10, STEEL, METAL, 14, 6, rz(90))
    lantern(m,(0,1599,-1134), 1.032)


def broth(m):
    # A smaller, portable version of the inn's earthenware stew bowl.
    from taproom import bowl
    with m.at(basis=np.eye(3)*.79):
        bowl(m, '65828a')


def spoon(m):
    # Local zero is the scoop, grip +147 mm along the handle.
    m.lathe([(-10,0),(-8,12),(-3,19),(4,22),(6,21),
             (4,18),(-2,14),(-6,0)], WALNUT, WOOD, 20,
            warp=lambda p,a,y: p * [1.32,1,1])
    m.tube([(23,2,0),(39,7,0),(79,12,0),(178,12,0),(201,12,0)],
           6.8, WALNUT, WOOD, 10, cap=True)
    m.oval((186,12,0), (21,8.5,12), OAK, WOOD)
    for x in (167,173):
        m.ring((x,12,0),7,1.3,HORN,WOOD,12,5,rz(90))
