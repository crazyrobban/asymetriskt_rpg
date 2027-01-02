"""Chiseled limestone, stained glass and spires for the northern road."""
from math import sin, cos, pi, tau, degrees
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, PAINT, BRASS, METAL, LAMP, rx, ry,
                  rz, orient, xyz, tint, bezier)
from craft import (GOLD, BRONZE, IRON, STEEL, SOOT, OAK, WALNUT, DARK, PINE,
                   HORN, STONE, SLATE, GLASS, rivet, lantern, strip)
from houses import (ASH, CHALK, CHAR, MORTAR, BEAM, IRONWOOD, BOARD, bond, slate, crack)

IVORY, SAND, BASALT = 'cfbc9d', 'a2957f', '4b474a'
BLUE, RUBY, SKY = '175068', '6e2331', '428aa6'
TILE = '383946'


def lancet(m, h, r, lit=True):
    # Twin lancets and a quatrefoil, in a pointed arch.
    for s in SIDES:
        with m.at(basis=np.diag([s,1,1])):
            for i in range(10):
                a = np.linspace(0,pi/2,11)[i:i+2]
                p = xyz(r*np.cos(a)**1.39,h+1.79*r*np.sin(a)**1.17,0)
                m.grid(np.array([p*np.array([0,1,1]),p]),SOOT,STONE)
                m.bar(p[0],p[1],(139,279),SAND,STONE)
            m.box((r,h/2,51),(148,h,208),SAND,STONE,8)
            m.box((r*.52,h*.5,11),(r*.97,h,48),SOOT,STONE)
            for i in range(7):
                x = .47*r
                y = h*(i+.58)/7
                m.box((x,y,39),(r*.79,h*.12,21),
                      [SKY,BLUE,RUBY,BLUE,SKY,BLUE,RUBY][i], LAMP if lit else GLASS)
                m.box((x,y,53),(r*.25,r*.25,16),GOLD if i in (0,3,6) else BLUE,
                      LAMP if lit else GLASS,basis=rz(45))
            m.oval((r*.452,h,36),(r*.39,r*.77,21),SKY if lit else BLUE,LAMP if lit else GLASS,12,6)
            m.box((r*.46,h*.516,69),(21,h,48),IRON,METAL)
    m.box((0,h*.5,69),(69,h+157,132),SAND,STONE,9)
    m.box((0,0,66),(2*r+381,192,322),SAND,STONE,14)
    m.ring((0,h+r*.892,16),r*.443,43,SAND,STONE,16,6,rx(90))
    m.oval((0,h+r*.892,5),(r*.379,r*.379,24),RUBY,LAMP if lit else GLASS,10,6)
    for i in range(4):
        with m.at((0,h+r*.892,0),rz(90*i)):
            m.oval((0,r*.205,39),(r*.104,r*.151,19),GOLD,LAMP if lit else GLASS,10,5)


def rose(m):
    m.oval((0,0,-12),(1558,1558,96),SOOT,STONE,40,6)
    for r,z,w in ((1612,41,134),(1447,101,58),(1128,112,54),(466,121,39),(271,128,26)):
        m.ring((0,0,z),r,w,IVORY,STONE,48,7,rx(90))
    for i in range(16):
        with m.at(basis=rz(22.5*i)):
            m.oval((0,772,97),(127,327,24),SKY if i%2 else RUBY,LAMP,12,5)
            m.box((0,769,123),(94,94,12),GOLD,LAMP,basis=rz(45))
            m.oval((0,1278,94),(213,89,29),BLUE if i%2 else SKY,LAMP,10,5)
            for s in SIDES:
                m.bar((0,421,131),(s*187,834,131),46,IVORY,STONE)
                m.bar((s*187,834,131),(0,1106,131),39,SAND,STONE)
            m.oval((0,1614,177),(81,86,61),SAND,STONE,8,4)
            m.oval((0,334,121),(45,64,28),RUBY,LAMP,7,4)
    m.oval((0,0,119),(228,228,48),GOLD,LAMP,14,5)


def steeple(m, bottom, height, radius, sides=8):
    with m.at((0,bottom,0)):
        m.lathe([(0,0),(0,radius),(height,129),(height,0)],TILE,SLATE,sides)
        for i in range(sides):
            with m.at(basis=ry(i*360/sides)):
                m.bar((0,0,radius),(0,height,114),88,IRON,METAL)
        for j in range(9):
            y = height*(j/10)
            r = radius*(1-j/10)+129*j/10+71
            m.lathe([(y-43,r),(y+32,r-9)],tint(TILE,1.31),SLATE,sides)
        m.lathe([(height-117,142),(height+216,153),(height+863,37),(height+875,0)],BRONZE,BRASS,sides)
        m.oval((0,height+261,0),(174,184,174),BRONZE,BRASS,10,6)


def portal(m):
    # The oak leaves open inward against the jambs. Keep both sets of
    # wrought-iron straps and the hanging pulls on the moving wood.
    for s in SIDES:
        with m.at(basis=np.diag([s,1,1])):
            with m.at((1465,0,-12),ry(-94)), m.at((-1465,0,-102)):
                for i in range(7):
                    m.box((111+i*215,1899,102),(209,3470,161),tint(IRONWOOD,1+.11*sin(i)),WOOD,6)
                for y in (681,2286,3296):
                    m.box((854,y,212),(1414,114,74),IRON,METAL,9)
                    for x in (264,667,1043,1522):
                        rivet(m,(x,y,251),37,BRONZE)
                    m.oval((127,y,214),(114,153,51),IRON,METAL,8,4)
                rivet(m,(243,1552,203),116,BRONZE)
                m.ring((243,1447,319),139,29,IRON,METAL,18,6,rx(90))
            for x in (1617,1911,2151):
                m.box((x,1791,167),(227,3673,311),SAND,STONE,16)
                m.box((x,311,169),(356,696,443),ASH,STONE,24)
                m.box((x,3511,124),(373,281,510),IVORY,STONE,17)
            for x in (1648,2020):
                for i in range(10):
                    a = (i+.5)*pi/20
                    m.box((x*cos(a),3539+x*sin(a),144),(385,x*.142,388),SAND,STONE,11,rz(degrees(a)))
            lantern(m,(2663,2413,442),1.85)
            m.box((2663,2774,223),(79,74,514),IRON,METAL)
    for r in (369,712):
        m.ring((0,4234,116),r,49,BRONZE,BRASS,24,7,rx(90))
    for i in range(8):
        with m.at((0,4234,99),rz(i*45)):
            m.oval((0,395,0),(81,337,56),BRONZE,BRASS,8,4)


def priory(m):
    rng = np.random.default_rng(763)
    # A stone shell with a clear 2.9 m entrance, matching the playable nave.
    for s in SIDES:
        m.box((s*4160,4031,0),(441,8308,12411),MORTAR,STONE,cuts=3)
        m.box((s*2695,4031,5990),(2490,8308,431),MORTAR,STONE,cuts=3)
    m.box((0,4031,-5990),(7880,8308,431),MORTAR,STONE,cuts=3)
    m.box((0,5914,5990),(2900,4542,431),MORTAR,STONE,cuts=2)
    for side in range(4):
        with m.at(basis=ry(90*side)):
            w,d = (6210,4383) if side%2 else (4383,6210)
            with m.at((0,0,d)):
                if side == 0:
                    for s in SIDES:
                        with m.at((s*(w+1450)/2,0,0)):
                            bond(m,rng,w-1450,3688,863,461,CHALK,132)
                    with m.at((0,3688,0)):
                        bond(m,rng,w*2,4335,863,461,CHALK,132)
                else:
                    bond(m,rng,w*2,8023,863,461,CHALK,132)
                for y in (255,779,1488,7865,8189):
                    gap = 1590 if side == 0 and y < 3600 else 0
                    width = w + 158 - gap
                    for s in SIDES:
                        m.box((s*(gap+width/2),y,91),(width,224,288),ASH if y<300 else SAND,STONE,14)
                for x in ([-5548,-1867,1867,5548] if side%2 else [-3698,3698]):
                    m.box((x,4112,279),(916,8409,842),CHALK,STONE,32)
                    m.box((x,387,468),(1368,929,1214),ASH,STONE,21)
                    for y in (1131,4577,7661,8244):
                        m.box((x,y,321),(1121,279,1121),IVORY,STONE,23)
                    with m.at((x,8333,349),ry(45)):
                        steeple(m,0,1734,776,4)
                if side%2:
                    for i in range(-1,2):
                        with m.at((i*3667,1731,104)):
                            lancet(m,3718,889,side==1 or i==0)
                else:
                    with m.at((0,8200,0)):
                        m.grid(np.array([[[-4382,0,0],[4382,0,0]],[[0,4151,0],[.01,4151,0]]]),
                               CHALK,STONE)
                        for s in SIDES:
                            m.bar((0,4182,41),(s*4653,0,41),177,SAND,STONE)
                    if side==0:
                        with m.at((0,0,83)):
                            portal(m)
                        with m.at((0,7563,157)):
                            rose(m)
                    else:
                        for x in (-1781,1781):
                            with m.at((x,1731,91)):
                                lancet(m,3021,746,False)
    with m.at((0,8177,0)):
        slate(m,rng,4840,4301,13207,TILE)
    with m.at((0,10433,-3071),ry(22.5)):
        m.lathe([(-2264,2519),(4366,2519)],CHALK,STONE,8)
        for k in range(8):
            with m.at(basis=ry(k*45+22.5)):
                with m.at((0,2074,2342)):
                    lancet(m,1342,437,False)
            with m.at(basis=ry(45*k)):
                m.box((0,2146,2454),(247,4064,273),SAND,STONE)
        for y in (1633,4221,4496):
            strip(m,(0,y,0),2721,237,IVORY,STONE,8,83)
        steeple(m,4561,7153,3078)
