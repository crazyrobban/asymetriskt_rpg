"""Dunmourn's curtain walls, twin barbicans and raised portcullis."""
from math import sin, cos, pi, tau, degrees
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, PAINT, BRASS, METAL, LAMP, rx, ry,
                  rz, xyz, tint, bezier)
from craft import (GOLD, BRONZE, IRON, STEEL, SOOT, OAK, WALNUT, DARK,
                   STONE, SLATE, EMBER, rivet, lantern, strip)
from houses import (ASH, CHALK, CHAR, MORTAR, BEAM, IRONWOOD, BOARD, bond, crack)
from abbey import steeple, lancet, SAND, BASALT, TILE

GRANITE, LICHEN, ROCK = '777476','8d8a85','5d5857'
DUST, PALE, IRONSTONE = '766b62', 'a29c91', '444045'


def slit(m, y):
    m.box((0,y,32),(202,1059,72),'181624',STONE)
    m.box((0,y+49,38),(614,124,94),'181624',STONE)
    for s in SIDES:
        m.box((0,y+s*551,66),(519,141,212),PALE,STONE,11)
        m.box((s*197,y,0),(163,1014,118),ROCK,STONE)


def corbel(m):
    for i in range(4):
        m.box((0,197*i,93*i),(541+i*83,202,436+127*i),
              [DUST,LICHEN,ROCK,PALE][i],STONE,12 if i==3 else 0)


def tooth(m, w=971):
    m.box((0,492,0),(w,997,704),GRANITE,STONE,23)
    m.box((0,1032,0),(w+112,193,792),LICHEN,STONE,18)
    m.box((0,1146,0),(w,66,703),ROCK,SLATE)


def rampart(m):
    # 12.68 m run along X, coping at 8.44 m. Front points outwards.
    rng = np.random.default_rng(8149)
    m.box((0,3172,0),(12680,6703,2660),IRONSTONE,STONE,cuts=6)
    for a in [0,180]:
        with m.at(basis=ry(a)):
            with m.at((0,-267,1371)):
                bond(m,rng,12680,7020,1051,429,GRANITE,171)
                for y in (609,1118,4241,6136,6893):
                    m.box((0,y,114),(12681,147,332),ROCK,STONE)
                for x in (-5806,-2173,2182,5819):
                    slit_x = rng.uniform(-6191,6134)
                    crack(m,rng,(slit_x,4921,108),2123)
                    with m.at((x,-137,173)):
                        m.box((0,3159,0),(944,6341,711),DUST,STONE,16)
                        for i in range(3):
                            m.box((0,485+i*551,119),(1369-i*132,542,1021-i*109),ROCK,STONE,11)
                        m.box((0,6151,131),(1335,287,847),LICHEN,STONE,16)
                for x in (-3951,0,3951):
                    with m.at((x,0,124)):
                        slit(m,5057)
                for i in range(10):
                    with m.at(((i-4.5)*1268,5932,148)):
                        corbel(m)
            m.box((0,6631,0),(12681,311,4168),LICHEN,STONE,11)
            m.box((0,6971,0),(12681,369,3912),GRANITE,STONE)
            m.box((0,7211,1580),(12681,274,784),ROCK,STONE)
    for i in range(7):
        with m.at(((i-3)*1811,7291,1566)):
            tooth(m,1038)


def drum(m, high, seed):
    rng = np.random.default_rng(seed)
    n = 22
    count = 30 if high else 23
    top = count*491
    m.lathe([(-233,3192),(top,3192)],IRONSTONE,STONE,n)
    for j in range(count):
        radius = 3196 + max(0,4-j)*106
        for i in range(n):
            angle = 360*(i+.5*(j%2))/n
            with m.at(basis=ry(angle)):
                m.box((0,j*491+171,radius),(radius*.285,478,181),
                      tint(GRANITE,rng.uniform(.78,1.14)),STONE)
    for j in (3,10,19):
        strip(m,(0,j*491,0),3423,172,LICHEN,STONE,n,12)
        strip(m,(0,j*491-211,0),3398,231,ROCK,STONE,n,-12)
    for i in range(9):
        with m.at(basis=ry(40*i)):
            with m.at((0,0,3277)):
                slit(m,3721)
                slit(m,7623)
                if high:
                    with m.at((0,10767,164)):
                        lancet(m,1394,455,i%4==0)
            for y in (1004,9028):
                m.box((0,y,3403),(204,412,127),ROCK,STONE)
    for i in range(18):
        with m.at(basis=ry(i*20)):
            with m.at((0,top-965,3369)):
                corbel(m)
            with m.at((0,top+631,3541)):
                if i%2==0:
                    tooth(m,1368)
    m.lathe([(top-184,3234),(top-176,4091),(top+111,4091),
             (top+186,3997),(top+642,3976),(top+642,3132),
             (top+89,3132),(top+89,0)],LICHEN,STONE,36)
    strip(m,(0,top+136,0),4196,179,ROCK,STONE,36,-32)
    strip(m,(0,top+587,0),4043,177,PALE,STONE,36,53)
    if high:
        m.lathe([(top+61,2981),(top+2672,2787),(top+2696,0)],DUST,STONE,16)
        for i in range(16):
            with m.at(basis=ry(i*22.5)):
                m.box((0,top+1793,2800),(340,1354,176),IRONSTONE,STONE)
        steeple(m,top+2369,7332,3605,16)
    else:
        for i in range(6):
            with m.at(basis=ry(i*60)):
                m.box((0,top+205,3812),(1184,163,111),ROCK,STONE)


def bastion(m):
    drum(m,False,1282)


def barbican(m):
    drum(m,True,3246)


def ring_stones(m, r, h, z, depth, width, n, dye):
    for i in range(n):
        a = pi*(i+.5)/n
        key = 141 if i==n//2 else 0
        m.box((r*cos(a),h+r*sin(a),z),(width+key,pi*(r-width*.19)/n-11,depth+key),
              tint(dye,1.01+.117*sin(i*3.7)),STONE,17,rz(degrees(a)))


def portcullis(m):
    # Through gate, radius 4.54, at least 5.7 m overhead on the carriageway.
    rng = np.random.default_rng(576)
    r,h = 4540,4124
    top = h+r
    for s in SIDES:
        m.box((s*5521,4521,0),(1992,9271,3973),GRANITE,STONE)
    m.box((0,10107,0),(12716,3101,4077),IRONSTONE,STONE)
    a = np.linspace(-pi/2,pi/2,45)
    m.grid(xyz(r*np.sin(a),h+r*np.cos(a),np.array([[-2036],[2036]])),ASH,STONE)
    for z in np.linspace(-1977,1977,4):
        ring_stones(m,r+13,h,z,273,394,25,ROCK)
    for k in [0,180]:
        with m.at(basis=ry(k)):
            with m.at((0,0,2036)):
                p = xyz(r*np.sin(a),h+r*np.cos(a),0)
                m.grid(np.array([p,xyz(r*np.sin(a),top,0)]),DUST,STONE)
                for s in SIDES:
                    for i in range(9):
                        m.box((s*4911,196+i*455,156),(841,439,619),tint(LICHEN,1+.11*sin(i)),STONE,19)
                    m.box((s*4913,4068,73),(1119,269,954),PALE,STONE,23)
                    m.box((s*4834,372,91),(1111,849,788),ROCK,STONE,16)
                    m.box((s*4591,3207,557),(132,99,694),IRON,METAL)
                    lantern(m,(s*4591,2788,848),2.03)
                ring_stones(m,r+143,h,171,628,579,31,PALE)
                ring_stones(m,r+504,h,156,382,204,37,LICHEN)
                with m.at((0,8591,0)):
                    bond(m,rng,12161,2981,1058,428,GRANITE)
                for i in range(7):
                    with m.at(((i-3)*1588,10848,166)):
                        corbel(m)
                m.box((0,11628,221),(12463,451,1114),LICHEN,STONE,11)
                for i in range(7):
                    with m.at(((i-3)*1616,11828,457)):
                        tooth(m,961)
                for s in SIDES:
                    with m.at((s*3171,0,71)):
                        slit(m,9827)
    for x in range(-4,5):
        bottom = 6354 - (x/4)**2 * 863
        m.box((x*864,(bottom+9019)/2,0),(159,9019-bottom,177),IRON,METAL,15)
        with m.at((x*864,bottom,0)):
            m.lathe([(-342,0),(0,163),(64,119)],STEEL,METAL,6)
    for y in (6627,7214,7800):
        m.box((0,y,58),(7748,141,136),IRON,METAL,13)
        for i in range(-4,5):
            rivet(m,(i*864,y,131),46,STEEL)


def brazier(m):
    m.lathe([(-104,264),(111,272),(163,201),(263,172),(387,106),(1054,74),
             (1103,143),(1166,132),(1222,192),(1341,309),(1461,417),(1577,472),
             (1643,466),(1647,406),(1431,288),(1359,0)],IRON,METAL,15)
    for y,r in [(121,259),(306,157),(1009,101),(1184,174),(1589,471)]:
        m.ring((0,y,0),r,17,BRONZE,BRASS,20)
    for i in range(11):
        with m.at(basis=ry(i*360/11)):
            m.bar((0,1329,301),(0,1741,483),34,IRON,METAL)
            rivet(m,(0,1492,392),32,BRONZE)
    for i in range(23):
        a = i*2.39
        d = (i/23)**.5*346
        m.oval((d*sin(a),1553+27*sin(i*1.72),d*cos(a)),
               (107,76,96),'f26815' if i%3==0 else SOOT,EMBER if i%3==0 else STONE,6,4)


def crest(m):
    # Broken sun above three swords, picked up again in the gate banners.
    m.box((0,0,0),(4826,1174,241),IRONWOOD,WOOD,24)
    for s in SIDES:
        m.box((0,573*s,129),(4881,94,105),BRONZE,BRASS,16)
        m.box((2386*s,0,129),(105,1239,105),BRONZE,BRASS,16)
        for i in range(3):
            rivet(m,(s*2215,384*(i-1),148),43,STEEL)
