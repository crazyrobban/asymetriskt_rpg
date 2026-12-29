"""Equipment carried between work stops. Handles are expressed in local mm."""
from math import sin, cos, pi, tau
import numpy as np
from mesh import (X, Y, Z, O, SIDES, WOOD, LEATHER, BRASS, METAL, ROPE, FRUIT, LEAF,
                  WOOL, LINEN, GLAZE, rx, ry, rz, xyz, tint, bezier)
from craft import (GOLD, BRONZE, HORN, IRON, STEEL, SOOT, OAK, WALNUT, DARK, PINE,
                   WHEAT, IVORY, rivet, strip)

BARK = '51342b'
HEMP = 'c7975c'


def apple(m, rng):
    colour = rng.choice(['b72218', 'df4621', 'e4821e', '9da02a', 'ce2b1f'])
    m.lathe([(-30, 0), (-34, 12), (-26, 22), (-6, 34), (11, 37),
             (27, 30), (32, 18), (23, 3), (23, 0)], colour, FRUIT, 11)
    m.tube([(0,23,0), (1,35,0), (4,43,0)], [3,2,1], DARK, WOOD, 5)
    m.oval((17,36,0), (19,3,9), '517339', LEAF, 7, 4, rz(11))


def basket(m):
    # The centres of the bent hazel handles are (+/-264, 242, 0).
    rng = np.random.default_rng(42)
    m.lathe([(0,0,0),(0,184,110),(178,245,162),(180,228,146),(40,178,101),
             (32,0,0)], WALNUT, WOOD, 28)
    a = np.linspace(0,tau,97)
    for i in range(13):
        r = 190+4.9*i + 3.8*np.cos(12*a + i*pi)
        p = xyz(r*np.sin(a), 10+i*13, (r-79)*np.cos(a))
        m.tube(p,7,tint(HEMP,rng.uniform(.78,1.12)),ROPE,5,loop=True)
    for i in range(24):
        t = i*tau/24
        m.tube([(191*sin(t),4,112*cos(t)), (251*sin(t),178,171*cos(t))],
               6,OAK,WOOD,5)
    for h in (9,172,184):
        m.ring((0,h,0),(254 if h>40 else 194,1,173 if h>40 else 116),8.4,PINE,ROPE,32)
    for s in SIDES:
        curve = bezier([(s*221,127,-56),(s*286,282,-83),(s*286,282,83),(s*221,127,56)],16)
        m.tube(curve,10,OAK,WOOD,9)
        m.tube(curve[5:12],13,HEMP,ROPE,9)
        for side in SIDES:
            rivet(m, (s*245,158,side*57), 9,BRONZE,s*X)
    for z in range(-1,2):
        for x in range(-3,4):
            if abs(x)+abs(z)>3:
                continue
            with m.at((x*66,157+rng.uniform(-7,8),z*71), ry(rng.uniform(0,359)) @ rz(rng.uniform(-43,43))):
                apple(m,rng)
    for i in range(7):
        with m.at(((i%4-1.6)*73,211,(i//4-.5)*68),ry(rng.uniform(0,359)) @ rx(rng.uniform(-24,24))):
            apple(m,rng)


def pail(m):
    # Local origin in the palm. The bail stays vertical as the pail sways.
    m.lathe([(-468,0),(-468,121),(-193,164),(-193,146),(-395,119),(-396,0)],
            WALNUT,WOOD,24)
    for i in range(14):
        with m.at(basis=ry(i*360/14)):
            a = np.linspace(-.212,.212,5)
            h = np.array([[-460],[-349],[-198]])
            r = 126+(h+460)*.156
            m.grid(xyz(r*np.sin(a),h,r*np.cos(a)),tint(PINE,.76+.19*sin(i)),WOOD)
    for y,r in [(-440,132),(-234,165),(-198,169)]:
        strip(m,(0,y,0),r,19,IRON,METAL,32,taper=3)
    for s in SIDES:
        m.box((s*171,-213,0),(11,83,60),IRON,METAL,4)
        rivet(m,(s*182,-205,0),15,BRONZE,s*X)
        m.ring((s*182,-178,0),23,6,STEEL,METAL,16,6,rz(90))
    a = np.linspace(-pi/2,pi/2,29)
    m.tube(xyz(180*np.sin(a), 175*(np.cos(a)-1),0),6,IRON,METAL,10,cap=True)
    m.tube([(-63,-5,0), (0,0,0), (63,-5,0)],14,OAK,WOOD,10,cap=True)
    m.lathe([(-253,0),(-253,148),(-241,150),(-243,0)], '335567', GLAZE,24)


def broom(m):
    rng = np.random.default_rng(531)
    m.lathe([(104,3),(210,21),(1410,15),(1564,17),(1587,9),(1590,0)],
            OAK,WOOD,11)
    for i in range(67):
        a = i*2.39
        f = (i/67)**.5
        x, z = sin(a)*f, cos(a)*f
        p = np.array([(169*x+13,rng.uniform(0,23),83*z),(120*x,135,61*z),
                      (61*x,244,51*z),(44*x,302+rng.uniform(-21,32),39*z)])
        m.tube(p,[8,11,10,7],tint(WHEAT,rng.uniform(.48,.97)),ROPE,5,cap=True)
    for y in [174,188,202,252,268]:
        m.ring((0,y,0),(105 if y<225 else 64,1,66 if y<225 else 57),10.2,
               '784333',LEATHER,18)
    for h in (807,1092,1338):
        strip(m,(0,h,0),19,27,DARK,LEATHER,12)
        strip(m,(0,h+6,0),20,6,HEMP,ROPE,12)


def billet(m, length, radius, rng):
    """Split alder. Aligned with X."""
    with m.at(basis=rz(-90)):
        colour = tint(BARK,rng.uniform(.74,1.21))
        m.lathe([(-length*.5,radius*.96),(-length*.25,radius*1.03),
                 (.37*length,radius),(.5*length,radius*.98)],colour,WOOD,11)
        for s in SIDES:
            y = s*length*.5
            m.lathe([(y,0),(y,radius*.97)],tint(HEMP,rng.uniform(.84,1.2)),WOOD,11)
            for k in range(2):
                m.ring((1,y+s,1),radius*(.29+.26*k),1.25,'84543c',WOOD,9,4)
            m.tube([(0,y+s,0),(s*radius*.19,y+s,radius*.33),(0,y+s,radius*.91)],1.8,DARK,WOOD,4)


def firewood(m):
    rng = np.random.default_rng(49)
    for i in range(3):
        for j in range(3-i):
            with m.at((rng.uniform(-20,20),46+i*83,(j-1+i*.5)*94),
                      ry(rng.uniform(-3,3)) @ rz(rng.uniform(-2,2))):
                billet(m,rng.uniform(515,650),rng.uniform(43,50),rng)
    for x in SIDES:
        for i in range(2):
            line = [(x*(155+13*i),y,z) for y,z in
                    [(-2,0),(-2,-95),(9,-129),(61,-145),(237,-45),
                     (261,-16),(261,16),(237,45),(62,145),(9,129),(-2,95),(-2,0)]]
            m.tube(line,7.4,HEMP,ROPE,7,loop=True)


def pike(m):
    m.lathe([(0,0),(1,24),(68,22),(77,18),(2180,16),(2200,11)],
            WALNUT,WOOD,11)
    for h,r,height in [(4,25,53),(58,24,17),(738,20,19),(917,20,17),
                       (1260,20,22),(2012,18,31),(2055,19,125)]:
        strip(m,(0,h,0),r,height,BRONZE if height<36 else IRON,METAL,14)
    for i in range(13):
        strip(m,(0,1128+10*i,0),18.6,9,HEMP,ROPE,12)
    m.lathe([(2130,10,8),(2170,58,18),(2230,46,16),(2390,12,8),(2463,0,0)],
            'a2aab0',METAL,4)
    for s in SIDES:
        m.bar((0,2130,0),(s*82,2197,0),(18,14),STEEL,METAL,4)
        m.tube([(0,2152,s*14),(0,2224,s*17),(0,2401,s*5)],[7,4,0],GOLD,BRASS,6)
    for i in range(3):
        with m.at((0,2037,0),ry(i*120-20)):
            curve = bezier([(12,0,0),(118,-55,0),(24,-146,0),(99,-232,0)])
            m.grid(np.stack([curve-14*X,curve+14*X],axis=1),'962d27',WOOL)


def _sheave(m, x):
    with m.at((x,0,0),rz(-90)):
        m.lathe([(-44,0),(-44,137),(-34,151),(-19,151),(-13,126),
                 (13,126),(19,151),(34,151),(44,137),(44,0)],OAK,WOOD,28)
        for h in (-31,31):
            strip(m,(0,h,0),153,16,IRON,METAL,32)
        for n in range(6):
            with m.at(basis=ry(n*60)):
                rivet(m,(0,46,99),13,BRONZE,Y)


def drum(m):
    # A two-turn drop wound on a 9 cm radius. The winch stands on the
    # garden side of the well, whichever side of the street that is.
    with m.at(basis=rz(-90)):
        m.lathe([(-1691,0),(-1691,71),(-1618,78),(1786,78),(1786,0)],PINE,WOOD,16)
        for x in (-1647,-1283,-205,205,1271,1616,1752):
            strip(m,(0,x,0),87,56,IRON,METAL,16)
        for x in (-172,172):
            strip(m,(0,x,0),102,15,BRONZE,BRASS,24)
        for x in np.linspace(-146,146,14):
            m.ring((0,x,0),88,12,HEMP,ROPE,26,6)
    _sheave(m,1696)


def crank(m):
    _sheave(m,1696)
    m.bar((1437,0,0),(1902,0,0),88,IRON,METAL,7)
    m.box((1844,-72,0),(64,279,62),WALNUT,WOOD,9)
    m.box((1844,-191,0),(68,47,74),BRONZE,BRASS,8)
    with m.at((1844,-185,0),rz(-90)):
        m.lathe([(19,0),(19,23),(73,23),(82,32),(103,26),
                 (249,26),(266,32),(283,27),(299,0)],OAK,WOOD,14)
        for x in (88,265):
            strip(m,(0,x,0),32,12,IRON,METAL,16)
    rivet(m,(1906,0,0),31,BRONZE,X)


def drive(m):
    # Taut straps riding on both grooved wheels, with the upper bearing
    # outboard of the oak post. Fixed handhold below the leather straps.
    for sign in SIDES:
        m.box((1696,358,sign*133),(24,718,14),DARK,LEATHER,4)
        for h,r in ((0,-1),(716,1)):
            a = np.linspace(0,pi,23)
            m.tube(xyz(1696,h+r*133*np.sin(a),133*np.cos(a)),9,DARK,LEATHER,7)
        for h in (0,716):
            m.box((1460,h,sign*121),(256,211,27),IRON,METAL,9)
            rivet(m,(1460,h,sign*134),27,BRONZE,sign*Z)
    m.bar((1460,0,92),(1460,0,268),67,WALNUT,WOOD,8)
    m.bar((1441,0,263),(1714,0,263),51,WALNUT,WOOD,11)
    for x in (1516,1684):
        m.box((x,0,263),(18,58,58),BRONZE,BRASS,7)
    rivet(m,(1715,0,263),18,BRONZE,X)
