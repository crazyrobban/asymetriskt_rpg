"""Work tools and the surfaces with which they make contact. Units are mm."""
from math import sin, cos, pi, tau
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, LEATHER, BRASS, METAL, ROPE, FRUIT,
                  LEAF, rx, ry, rz, orient, xyz, tint, bezier)
from craft import (GOLD, BRONZE, IRON, STEEL, SOOT, OAK, WALNUT, DARK, PINE,
                   HORN, STONE, EMBER, rivet, strip)

BARK, OXIDE, COAL = '493128', '60534d', '221c21'


def stump(m, r, h):
    m.lathe([(-30, r*1.1),(h*.42,r),(h,r*.96),(h,0)],DARK,WOOD,16)
    for i in range(19):
        with m.at(basis=ry(i*360/19)):
            m.bar((0,-10,r*1.06),(0,h-4,r*.93),(r*.32,r*.134),
                  tint(BARK,.96+.23*sin(i*2.7)),WOOD,4)
    for y,k in [(70,1.14),(h-80,1.02)]:
        strip(m,(0,y,0),k*r,46,IRON,METAL,32,-1)
        for i in range(11):
            with m.at(basis=ry(i*360/11)):
                rivet(m, (0,y,r*k), 10, STEEL, Z)


def anvil(m):
    # Strike at x = 0, on the 20 mm hot bar atop the 802 mm anvil.
    stump(m,262,476)
    for s in SIDES:
        m.box((s*128,499,0),(139,46,324),OXIDE,METAL,12)
        for t in SIDES:
            rivet(m,(s*127,522,t*126),18,IRON,Y)
    m.box((0,557,0),(369,103,236),IRON,METAL,17)
    m.box((0,642,0),(210,153,151),IRON,METAL,16)
    for s in SIDES:
        m.bar((s*101,645,0),(s*191,733,0),(85,169),IRON,METAL,12)
        m.bar((s*64,657,0),(s*123,558,0),(109,192),IRON,METAL,13)
    m.box((17,737,0),(526,107,199),IRON,METAL,14)
    m.box((29,784,0),(548,36,205),'766d6a',METAL,6)
    with m.at((242,725,0),rz(-90)):
        m.lathe([(0,67,98,0,0),(85,60,74,0,0),(148,39,48,13,0),(255,9,11,45,0),(259,0,0,46,0)],
                OXIDE,METAL,14)
    m.box((-323,756,0),(170,74,151),IRON,METAL,11)
    m.box((150,801,49),(39,3,41),SOOT,METAL,1)
    # From dark tang through glowing centre to the diamond point.
    with m.at((-235,812,0),rz(-90)):
        for a,b,lo,hi,c,k in [(-35,108,21,32,OXIDE,METAL),(108,138,32,36,'9a3620',METAL),
                 (138,166,36,36,'cf4318',EMBER),(166,286,36,33,'ff9c23',EMBER),
                 (286,375,33,27,'ed5911',EMBER),(375,456,27,1,'bd3818',EMBER)]:
            m.lathe([(a,0,0),(a,10,lo),(b,10,hi),(b,0,0)],c,k,6)
    rng = np.random.default_rng(375)
    for i in range(42):
        a,b = rng.uniform(0,tau),rng.uniform(310,570)
        m.oval((b*sin(a),3,b*cos(a)),(rng.uniform(6,23),6,9),OXIDE,METAL,5,3,ry(a*56))


def hammer(m):
    # Origin is the centre of the striking face, grip at (0, 94, 263).
    with m.at((0,94,0),rx(90)):
        m.lathe([(-67,0),(-67,18),(-17,21),(114,16),(258,19),(364,23),
                 (369,17),(369,0)],OAK,WOOD,12)
        for h in range(190,341,12):
            m.ring((0,h,0),19+(h-190)*.018,5,DARK,LEATHER,10,5)
        for y in (70,179,349):
            strip(m,(0,y,0),24,9,BRONZE,BRASS,16)
    m.box((0,97,0),(112,104,121),OXIDE,METAL,14)
    m.box((0,51,0),(92,57,99),IRON,METAL,9)
    m.box((0,16,0),(115,32,122),STEEL,METAL,8)
    m.box((0,159,0),(101,41,74),IRON,METAL,9)
    m.box((0,186,0),(117,26,56),STEEL,METAL,7)
    for s in SIDES:
        rivet(m,(56*s,98,0),19,BRONZE,s*X)


def tongs(m):
    # Origin at the jaws. Local Y along the handles.
    for s in SIDES:
        m.tube([(9*s,0,12*s),(16*s,55,9*s),(6*s,115,-5*s),(8*s,205,-14*s),
                (5*s,347,-16*s)], [11,9,13,9,8],IRON,METAL,7,cap=True)
        m.box((s*10,3,s*16),(16,47,26),OXIDE,METAL,4)
    m.tube([(-21,108,0),(21,108,0)],10,STEEL,METAL,9,cap=True)


def trestle(m):
    # Saw travels at x = 0. Top of the board is 841 mm.
    for x in (-1110,-252):
        with m.at((x,0,0)):
            for s in SIDES:
                m.bar((0,-15,402*s),(0,776,97*s),(93,110),WALNUT,WOOD,9)
            m.box((0,343,0),(98,78,528),OAK,WOOD,4)
            m.box((0,736,0),(140,96,603),OAK,WOOD,9)
            for s in SIDES:
                rivet(m,(71,726,123*s),19,IRON,X)
    m.box((-680,419,0),(892,115,96),WALNUT,WOOD,7)
    for x,w in [(-824,1637),(259,506)]:
        m.box((x,812,0),(w,58,187),PINE,WOOD,5,cuts=9)
    for s in SIDES:
        m.box((-707,773,s*136),(1535,42,76),OAK,WOOD,4)
    rng = np.random.default_rng(311)
    for i in range(99):
        m.box((rng.normal(-9,204),3+i%3,rng.normal(0,187)),
              (rng.uniform(5,16),7,rng.uniform(14,79)),tint(PINE,rng.uniform(.83,1.4)),
              WOOD,basis=ry(rng.uniform(0,360)) @ rx(6))


def saw(m):
    # Two-handled bow saw. Cut just below the lower edge of the frame.
    for z in (0,-750):
        m.box((0,156,z),(31,328,36),OAK,WOOD,6)
        m.box((0,38,z),(37,71,41),OXIDE,METAL,5)
        for s in SIDES:
            rivet(m,(21*s,21,z),8,STEEL,s*X)
    m.box((0,191,-375),(25,33,717),PINE,WOOD,4)
    for s in SIDES:
        m.bar((0,288,11),(0,288,-761),(8,9),DARK,ROPE,2)
        m.tube([(s*4,289,11),(s*4,286,-762)],4,'c28c54',ROPE,6)
    m.bar((0,187,-326),(0,341,-388),(17,26),WALNUT,WOOD,3)
    m.box((0,21,-375),(2,36,717),STEEL,METAL)
    for i in range(48):
        m.box((0,3,-26-i*14.8),(2,12,10),STEEL,METAL,basis=rx(37))
    with m.at((0,66,2),rx(101)):
        m.lathe([(0,14),(25,18),(43,18),(83,15),(129,21),(142,19),(147,0)],DARK,WOOD,10)
        strip(m,(0,21,0),19,12,BRONZE,BRASS,16)


def hearth(m, radius=363):
    rng = np.random.default_rng(16)
    m.lathe([(-30,0),(-30,radius),(45,radius),(40,0)],SOOT,STONE,24)
    for i in range(15):
        with m.at(basis=ry(i*24)):
            m.box((0,61,radius),(radius*.395,rng.uniform(120,176),138),
                  tint('605555',rng.uniform(.73,1.19)),STONE,26,rz(rng.uniform(-6,6)))
    for i in range(6):
        with m.at((0,80+16*i,0),ry(i*61) @ rz(85)):
            m.lathe([(-260,0),(-260,59),(262,53),(263,0)],SOOT,WOOD,9)
    for i in range(66):
        angle,r = i*2.39,(i/66)**.5*(radius-95)
        burning = rng.random()>.48
        m.oval((sin(angle)*r,rng.uniform(117,192),cos(angle)*r),(56,36,49),
               rng.choice(['d94316','ff882c']) if burning else COAL,EMBER if burning else STONE,
               6,4,ry(i*37))


def cookfire(m):
    hearth(m)
    for i in range(3):
        with m.at(basis=ry(i*120)):
            m.bar((0,34,299),(0,439,171),(52,46),IRON,METAL,7)
            m.box((0,48,289),(85,33,89),OXIDE,METAL,4)
    m.lathe([(292,0),(298,155),(335,234),(391,287),(472,323),(580,317),
             (701,272),(726,288),(740,273),(740,258),(715,255),(614,282),
             (533,289),(415,255),(369,139),(369,0)],IRON,METAL,32)
    for y,r,t in [(415,303,7),(625,302,9),(734,275,14)]:
        m.ring((0,y,0),r,t,OXIDE,METAL,32)
    for s in SIDES:
        m.box((s*304,618,0),(42,122,85),OXIDE,METAL,12)
        rivet(m,(s*326,586,0),12,BRONZE,X*s)
        m.ring((s*351,641,0),55,13,IRON,METAL,18,6,rx(90))
    m.lathe([(637,0),(637,279),(652,277),(652,0)],'ab5425',FRUIT,29)
    for i in range(49):
        a,r = 2.39*i,(i/49)**.5*248
        m.oval((r*sin(a),652,r*cos(a)),(18,9,12),
               ['d28933','a34018','523e24','809838'][i%4],FRUIT,7,4,ry(i*31))


def paddle(m):
    m.lathe([(0,0,0),(14,43,9),(94,34,10),(142,18,12),(167,14,14),
             (663,16,16),(704,23,23),(736,8,8),(737,0,0)],PINE,WOOD,12)
    for i in range(6):
        m.ring((0,569+i*13,0),16,5,WALNUT,LEATHER,10,5)
