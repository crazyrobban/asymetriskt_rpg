"""Half-timbered and damaged buildings on the road. Fronts face +Z.
The gables face the street. Rooflines and collisions are in buildings.gd.
"""
from math import sin, cos, pi, tau, atan2, degrees
import numpy as np
from mesh import (X, Y, Z, SIDES, WOOD, PAINT, BRASS, METAL, ROPE, LAMP,
                  rx, ry, rz, orient, xyz, tint, bezier)
from craft import (GOLD, BRONZE, IRON, STEEL, SOOT, OAK, WALNUT, DARK, PINE,
                   HORN, STONE, SLATE, PLASTER, GLASS, EMBER, rivet, lantern, cask)

OCHRE, LIME, COLD = 'b08b65', 'd4c299', 'a2a3a0'
ASH, CHAR, BURNT, BEAM = '6b6056', '302628', '423333', '583825'
CHALK, MORTAR, BRICK = '998a7d', '5e534e', '854a35'
IRONWOOD, BOARD = '523b33', 'a27451'


def bond(m, rng, width, height, block=606, course=284, dye=CHALK, depth=100, irregular=12):
    """Staggered courses facing +Z with a common backing."""
    for row in range(round(height/course)):
        x = -width/2
        while x < width/2-26:
            w = block*rng.uniform(.85,1.14)*(.53 if x==-width/2 and row%2 else 1)
            if x+w > width/2-block*.54:
                w = width/2-x
            m.box((x+w/2,row*course+course/2,rng.uniform(-irregular,irregular)),
                  (w-15,course-14,depth),tint(dye,rng.uniform(.79,1.1)),STONE)
            x += w


def casement(m, rng, state='shut', beams=BEAM, shutters=True):
    broken = state in ('scorched','boards')
    glow = state == 'light'
    m.box((0,0,45),(919,1310,108),'ffb258' if glow else ('201a1e' if broken else '383337'),
          LAMP if glow else GLASS)
    for s in SIDES:
        m.box((s*486,0,85),(91,1414,167),beams,WOOD,8)
        m.box((0,s*671,95),(1093,112,210 if s==1 else 314),beams,WOOD,9)
        if shutters and not broken:
            for i in range(3):
                m.box((s*(628+144*i),0,94),(141,1190,85),
                      tint(IRONWOOD,rng.uniform(.79,1.28)),WOOD)
            for y in (-432,432):
                m.box((s*777,y,153),(384,59,39),IRON,METAL)
    if state != 'scorched':
        for y in (-207,207):
            m.box((0,y,126),(921,38,53),beams,WOOD)
        m.box((0,0,129),(68,1247,57),beams,WOOD)
    if broken:
        for i in range(2 if state=='scorched' else 3):
            with m.at((0,-260+250*i,191+52*i),rz(rng.uniform(-31,31))):
                m.box((rng.uniform(-48,52),0,0),(1310,159,44),tint(BOARD,rng.uniform(.64,.99)),WOOD,4)
                for s in SIDES:
                    rivet(m,(s*531,0,25),14,IRON)


def door(m, boarded=False):
    m.box((0,1186,51),(1532,2395,221),DARK,WOOD)
    for i in range(7):
        m.box(((i-3)*177,1088,183),(172,2131,83),tint('734427',.88+.12*sin(2*i)),WOOD,6)
    for s in SIDES:
        m.box((s*729,1178,162),(196,2312,236),IRONWOOD,WOOD,9)
        m.box((s*734,182,156),(273,369,331),ASH,STONE,21)
    for y in [351,1718]:
        m.box((-119,y,247),(1029,93,46),IRON,METAL,5)
        for i in range(5):
            rivet(m,(-533+i*205,y,270),17,STEEL)
    m.box((0,2298,144),(1821,203,331),DARK,WOOD,9)
    m.box((0,45,261),(1764,99,550),CHALK,STONE,18)
    m.box((399,1115,240),(164,311,31),IRON,METAL,9)
    rivet(m,(401,1165,267),36,BRONZE)
    m.ring((401,1082,293),91,14,BRONZE,BRASS,16,6,rx(90))
    if boarded:
        for s in SIDES:
            m.box((0,1129,378+s*34),(2144,208,60),BOARD,WOOD,7,rz(s*40))
    else:
        for i in range(5):
            m.box((0,2530-20*i,131+153*i),(2174,106,147),WALNUT,WOOD,basis=rx(12))
        for s in SIDES:
            m.bar((s*787,1820,210),(s*787,2412,653),108,BEAM,WOOD)
        lantern(m, (1112,1887,294),1.25)
        m.bar((1112,2124,-21),(1112,2124,343),44,IRON,METAL)


def crack(m, rng, at, length):
    pos = np.array(at,float)
    for j in range(8):
        end = pos + np.array([rng.normal(-30,87),-length*rng.uniform(.085,.171),0])
        m.bar(pos,end,(rng.uniform(14,32),7),MORTAR,PLASTER)
        if j in (2,4):
            m.bar(end,end+[161,-36,0],(10,6),MORTAR,PLASTER)
        pos = end


def chimney(m, origin, rise, broken=False):
    rng = np.random.default_rng(358)
    with m.at(origin):
        m.box((0,rise/2,0),(840,rise,835),MORTAR,STONE)
        for i in range(4):
            with m.at((0,0,0),ry(i*90)):
                with m.at((0,321,426)):
                    bond(m,rng,905,rise-352,361,186,ASH if broken else BRICK,79)
            m.box((0,56+i*94,0),(1131-71*i,103,1122-71*i),ASH,STONE)
        for i in (0,1):
            m.box((0,rise-144+i*139,0),(1078-61*i,114,1067-61*i),ASH,STONE,14)
        m.box((0,rise+62,0),(821,44,816),SOOT,STONE)


def slate(m, rng, half, rise, length, dye, broken=False):
    # Lay overlapping courses on both slopes; chipped eaves, lighter drip edges.
    angle = degrees(atan2(rise,half))
    reach = np.hypot(half,rise)
    for s in SIDES:
        with m.at(basis=np.diag([s,1,1])):
            for z in np.linspace(-length/2+142,length/2-142,11):
                end = 1. if not broken else rng.uniform(.26,1.14)
                m.bar((0,rise-135,z),(half*end,rise*(1-end)-116,z),
                      (131,185),CHAR if broken else BEAM,WOOD,7)
            if broken:
                continue
            with m.at((0,rise,0),rz(-angle)):
                m.box((reach/2,-52,0),(reach,108,length),CHAR,WOOD)
                for row,x in enumerate(np.arange(101,reach,298)):
                    z = -length/2
                    while z < length/2:
                        w = rng.uniform(510,889)
                        if z==-length/2 and row%2:
                            w *= .51
                        if z+w > length/2-241:
                            w = length/2-z
                        m.box((x,47+rng.uniform(-7,7),z+w/2),(358,67,w-8),
                              tint(dye,rng.uniform(.83,1.11)),SLATE,basis=rz(5))
                        z += w
                for t in SIDES:
                    m.box((reach/2,-39,t*length/2),(reach+364,284,182),IRONWOOD,WOOD,13)
                    m.box((reach/2,77,t*length/2),(reach+428,65,215),dye,SLATE,6)
                m.box((reach,-104,0),(201,262,length+208),BEAM,WOOD,15)
    for i,z in enumerate(np.linspace(-length/2,length/2,15)):
        if broken and i%3!=0:
            continue
        m.tube([(0,rise+56,z-187),(0,rise+56,z+length/15)],
               [127,109],tint(dye,1.07+.15*sin(i)),SLATE,8,cap=True)


def gable(m, rise, half, dye, beams):
    ends = np.array([[[-half,0,0],[half,0,0]],[[-.1,rise,0],[.1,rise,0]]])
    m.grid(ends,dye,PLASTER)
    for i in range(-3,4):
        h = (1-abs(i)/4.)*rise
        m.box((half*i/4,h/2,25),(153,h,132),beams,WOOD)
    m.box((0,rise*.46,33),(half*1.12,154,192),beams,WOOD)
    for s in SIDES:
        m.bar((s*half*.9,81,39),(s*half*.508,rise*.467,39),121,beams,WOOD)
        m.bar((s*half,0,46),(0,rise,46),194,beams,WOOD)
    m.box((0,rise*.21,84),(773,964,137),SOOT,WOOD,21)
    for i in range(6):
        m.box((0,261+i*127,174),(716,92,68),beams,WOOD,basis=rx(9))


def lodging(m, noble):
    rng = np.random.default_rng(770 if noble else 95)
    levels = 3 if noble else 2
    tone = COLD if noble else LIME
    beams = '49302b' if noble else BEAM
    roof = '374251' if noble else '854831'
    for floor in range(levels):
        r = 3500 + floor*117
        with m.at((0,floor*2880,0)):
            m.box((0,1360,0),(r*2,3030,2*r),MORTAR if floor==0 else tone,
                  STONE if not floor else PLASTER,cuts=6)
            for side in range(4):
                with m.at(basis=ry(side*90)):
                    with m.at((0,0,r)):
                        if not floor:
                            bond(m,rng,r*2,2892,702,357,CHALK,136)
                            m.box((0,160,52),(r*2+174,372,222),ASH,STONE,12)
                        else:
                            for s in SIDES:
                                m.bar((s*(r-136),2410,46),(s*(r-1820),180,46),
                                      (178,149),beams,WOOD)
                            crack(m,rng,(rng.uniform(-900,1180),2474,4),867)
                        for x in (-r+38,-1260,1260,r-38):
                            m.box((x,1440,97),(207,2871,191),beams,WOOD,5)
                            if floor<levels-1:
                                m.bar((x,2176,186),(x,2824,538),162,beams,WOOD)
                        m.box((0,2856,141),(r*2+327,244,326),beams,WOOD,7)
                        m.box((0,2987,198),(r*2+473,81,390),BOARD,WOOD)
                        if floor==0 and side==0:
                            with m.at((0,0,78)):
                                door(m,not noble)
                        for j in (-1,0,1):
                            if j==0 and not floor and side==0:
                                continue
                            with m.at((j*2317,1542,18 if floor else 93)):
                                state = rng.choice(['boards','light','shut','shut'])
                                casement(m,rng,state,beams,side==0 and j!=0)
            for s in SIDES:
                m.box((0,2750,s*(r+286)),(r*2,57,51),BRONZE if noble else OAK,WOOD)
    peak = levels*2880
    rise = 3870 if noble else 3280
    with m.at((0,peak,0)):
        for t in (0,180):
            with m.at((0,0,r if t==0 else -r),ry(t)):
                gable(m,rise,r,tone,beams)
        slate(m,rng,r+628,rise,2*r+1190,roof)
        chimney(m,(2060,442,-1743),rise+365)
    if noble:
        for x in (-2530,2530):
            with m.at((x,-50,3924)):
                m.box((0,1522,0),(561,3102,633),ASH,STONE,19)
                m.box((0,202,0),(778,569,773),CHALK,STONE,21)
                m.bar((0,2834,0),(0,3733,-472),(562,479),CHALK,STONE,14,front=X)
                lantern(m,(0,1962,447),1.66)
                m.box((0,2228,223),(49,47,554),IRON,METAL)


def tenement(m):
    lodging(m,False)


def guildhall(m):
    lodging(m,True)


def scatter(m, rng, count, half, depth, rise):
    for i in range(count):
        radius = rng.uniform(.0,1.)**.5
        a = i*2.39
        p = (sin(a)*radius*half, rise*(1-radius**2)+rng.uniform(-41,59), cos(a)*radius*depth)
        rock = rng.uniform(.37,1.3)
        tone = rng.choice([MORTAR,BRICK,CHAR,ASH,IRONWOOD])
        m.box(p,np.array([327,167,231])*rock,tint(tone,rng.uniform(.8,1.16)),
              STONE,11 if i%7==0 else 0,ry(197*i) @ rx(rng.uniform(-41,46)) @ rz(rng.uniform(-30,30)))


def ruin_heap(m):
    rng = np.random.default_rng(413)
    m.oval((0,-81,0),(1346,433,921),MORTAR,STONE,11,5)
    scatter(m,rng,101,1480,947,369)
    for i in range(5):
        m.box((68*i-47,380-i*39,84*i-203),(1680-i*112,97,181),
              CHAR,WOOD,8,ry(rng.uniform(-39,38)) @ rz(rng.uniform(-35,33)))


def shell(m):
    rng = np.random.default_rng(131)
    m.box((0,1297,0),(6938,2808,6928),'322b2a',STONE,cuts=6)
    for k in range(4):
        with m.at(basis=ry(90*k)):
            with m.at((0,0,3500)):
                bond(m,rng,7000,2720,677,301,'77675a')
                m.box((0,2858,0),(7273,313,227),CHAR,WOOD,11)
                if k==0:
                    with m.at((0,0,41)):
                        door(m,True)
                else:
                    with m.at((0,1422,53)):
                        casement(m,rng,'scorched',CHAR)
                for s in SIDES:
                    with m.at((2135*s,1424,51)):
                        casement(m,rng,'scorched',CHAR)
                    m.box((s*3396,1476,54),(241,2892,279),CHAR,WOOD,7)
                for i in range(-4,5):
                    h = rng.uniform(622,2584)
                    x = i*790
                    m.box((x,h/2+2785,0),(774,h,202),tint(ASH,rng.uniform(.71,1.02)),PLASTER)
                    for j in range(3):
                        m.box((x+(j-1)*251,h+2753+rng.uniform(-46,126),9),(254,298,231),
                              MORTAR,STONE,basis=rz(rng.uniform(-18,18)))
                    crack(m,rng,(x,h+2661,108),h*.81)
                for x in (-3360,-998,1085,3317):
                    h = 3390 if abs(x)>3000 else rng.uniform(691,3084)
                    m.box((x,h/2+2692,134),(176,h,207),CHAR,WOOD,9,basis=rz(rng.uniform(-3,4)))
                m.box((-1988,4602,209),(169,4183,147),CHAR,WOOD,6,rz(-36))
                m.box((0,5934,38),(7200,211,198),BURNT,WOOD,9)
            # Structural wreckage, mostly below the eaves.
            m.bar((1741,3093,2411),(-3355,5141,2517),207,CHAR,WOOD,7)
    for z in SIDES:
        with m.at((0,5811,3420*z)):
            m.box((0,1346,0),(201,2822,216),CHAR,WOOD,11)
            for s in SIDES:
                m.bar((0,2591,0),(s*3830,-133,0),171,CHAR,WOOD,8)
    m.box((0,8431,0),(203,206,7430),CHAR,WOOD,9)
    with m.at((0,5894,0)):
        slate(m,rng,3800,2634,7291,'443330',True)
    chimney(m,(-2234,2651,-1511),5563,True)
    m.bar((2571,2445,3704),(304,60,4891),(164,195),CHAR,WOOD,9)
    for s in SIDES:
        with m.at((2026*s,0,3754),ry(183*(s+1))):
            ruin_heap(m)
    with m.at((0,2854,0)):
        scatter(m,rng,116,3239,2988,959)


def ironworks(m):
    rng = np.random.default_rng(423)
    # Centre of fire and chimney are at (0, 0). The flue towers above
    # a clay-tile lean-to with the open mouth on the street.
    m.box((0,1239,-522),(5515,2651,2881),MORTAR,STONE)
    for side in range(4):
        with m.at(basis=ry(side*90)):
            length = 5512 if side%2==0 else 2842
            with m.at((0,-58,900 if side==0 else 1956)):
                if not side%2:
                    bond(m,rng,length,2611,587,288,ASH)
            if side%2:
                with m.at((-520 if side==3 else 520,0,2747)):
                    bond(m,rng,2842,2620,571,287,ASH)
    # Smoke hood steps inward to the chimney.
    for i in range(9):
        m.box((0,2580+i*182,431-i*73),(3926-302*i,214,2786-193*i),
              tint('826458',.91+.13*sin(i*1.1)),STONE,17)
    chimney(m,(0,4059,-161),4361)
    m.box((0,521,1288),(2548,1038,951),ASH,STONE)
    m.box((0,916,1393),(2801,232,1405),CHALK,STONE,24)
    m.box((0,1706,972),(2009,1462,239),SOOT,STONE)
    m.box((0,1521,1118),(1672,1085,133),'3f1e18',STONE,11)
    for s in SIDES:
        for i in range(6):
            m.box((s*1100,1129+i*231,1282),(492,221,747),tint(BRICK,1.02-.082*i),STONE,12)
        m.box((s*1981,1240,1274),(1011,2420,580),IRONWOOD,WOOD,9)
        for i in range(5):
            m.box((s*1991,292+i*441,1595),(956,399,129),DARK,WOOD)
            for j in range(4):
                m.tube([(s*(1661+j*207),219+i*448,1502),(s*(1661+j*207),243+i*448,1713)],
                       93,tint(BOARD,rng.uniform(.7,1.1)),WOOD,7,cap=True)
        for z in (-1811,2854):
            m.box((s*2830,1524,z),(224,3332,213),BEAM,WOOD,13)
            m.box((s*2830,231,z),(395,531,391),ASH,STONE,16)
            m.bar((s*2830,2114,z),(s*1984,3104,z),153,BEAM,WOOD)
        m.box((s*2830,3071,321),(216,204,5700),BEAM,WOOD)
        lantern(m, (s*2786,2128,3075),1.25)
        m.box((s*2786,2335,2911),(46,51,369),IRON,METAL)
    for i in range(-4,5):
        a = i*.281
        m.box((1102*sin(a),2012+635*cos(a),1489),(303,564,774),
              tint(ASH,1.04-.08*sin(i)),STONE,19,rz(-degrees(a)))
    m.box((0,3131,2845),(6259,261,236),IRONWOOD,WOOD,12)
    with m.at((0,3100,415)):
        slate(m,rng,3373,1490,5806,'734135')
    for s in SIDES:
        with m.at((s*1577,0,-1848)):
            chimney(m,(0,1925,0),3221)
    for i in range(84):
        a = i*2.39
        r = (i/84)**.5
        m.oval((823*r*sin(a),1052+rng.uniform(-24,91),1526+382*r*cos(a)),(113,81,91),
               'fa7011' if i%2 else SOOT, EMBER if i%2 else STONE,7,4,ry(78*i))


def kiln(m):
    rng = np.random.default_rng(352)
    for y,r in enumerate([2104,2077,2031,1997,1956,1901,1869,1841,1757,1654,1546,1366,1217,1112,968,832,716,619]):
        for i in range(22):
            with m.at(basis=ry((i+.5*(y%2))*360/22)):
                m.box((0,y*229+66,r),(r*.297,217,257),
                      tint(BRICK,rng.uniform(.62,1.21)),STONE)
        m.lathe([(y*229-69,r-43),(y*229+168,r-44)],MORTAR,STONE,27)
    for i in range(3):
        m.lathe([(i*139+4011,571),(i*139+4136,826-i*39),(i*139+4144,542)],ASH,STONE,23)
    m.lathe([(4242,0),(4242,602)],SOOT,STONE,24)
    m.box((0,547,2120),(1318,1319,441),SOOT,STONE,43)
    m.box((0,485,2345),(979,1047,61),'532013',STONE,28)
    for i in range(11):
        a = pi*(i/10-.5)
        m.box((656*sin(a),903+656*cos(a),2196),(238,369,554),ASH,STONE,13,rz(-degrees(a)))
    for i in range(-3,4):
        m.box((135*i,533,2428),(51,1011,72),IRON,METAL,5)


def burnt_oak(m):
    # Wind-broken boughs, charred tips. All branch rings meet the parent.
    rng = np.random.default_rng(367)
    def branch(a, v, r, depth):
        n = v/np.linalg.norm(v)
        end = a+v
        half = a+v*.49 + rng.normal(0,r*.63,3)
        tone = tint(BURNT,rng.uniform(.79,1.09))
        m.tube([a,half,end],[r,r*.71,r*.46 if depth else r*.051],
               tone,WOOD,10 if depth>=3 else 6,cap=True)
        if depth:
            for i in range(2 if depth>1 else 3):
                wither = rng.uniform(.72,1.08)
                axis = ry(rng.uniform(0,359)) @ np.array([sin(wither),cos(wither),0])
                along = n + axis*rng.uniform(.63,1.54)
                if i==0:
                    along = axis*.93 + n*.14 - Y*.38
                child = along * np.linalg.norm(v)*rng.uniform(.52,.81)/np.linalg.norm(along)
                branch(end if i!=0 else half,child,r*.57,depth-1)
    branch(np.array([0.,-202.,0.]),np.array([113.,3321.,152.]),475,5)
    for i in range(8):
        with m.at(basis=ry(i*45)):
            m.tube([(0,867,0),(53,277,396),(4,53,936),(-84,-58,1691)],
                   [251,208,99,36],BURNT,WOOD,8)


def trestle_gate(m):
    # A checkpoint made of salvaged oak, pinned roughly into a new stone
    # footing. A pair of fire-damaged trade standards hangs from the beam.
    for s in SIDES:
        with m.at((4320*s, 0, 0)):
            m.box((0,2590,0), (371,5686,386), IRONWOOD,WOOD,24,cuts=6)
            m.box((0,281,0), (781,867,759), ASH,STONE,49)
            m.box((0,702,0), (831,174,807), CHALK,STONE,24)
            for y in (991,1834,4791,5138):
                m.box((0,y,0), (391,148,411),IRON,METAL,9)
                for x in (-123,123):
                    rivet(m,(x,y,209),36,BRONZE,Z)
            m.bar((0,3284,0),(-s*1691,4921,0),218,BEAM,WOOD,14)
            m.bar((0,2811,0),(s*394,3908,0),128,BEAM,WOOD,7)
            m.bar((0,4017,0),(s*441,3864,0),88,IRON,METAL,7)
            lantern(m,(s*426,3446,0),1.69)
            with m.at((0,5411,0)):
                m.lathe([(-61,238),(114,241),(332,99),(478,0)],IRON,METAL,6)
                m.oval((0,441,0),(97,103,97),BRONZE,BRASS,8,6)
            for i in range(6):
                m.ring((0,2731+34*i,0),253,21,HORN,ROPE,12,5)
    m.box((0,4997,0),(9773,411,389),BEAM,WOOD,31,cuts=8)
    m.box((0,5272,0),(10052,149,581),CHAR,WOOD,22)
    for x in (-1778,1778):
        m.box((x,4992,0),(181,447,418),IRON,METAL,11)
        for y in (4856,5136):
            rivet(m,(x,y,218),43,BRONZE,Z)
        for i in range(5):
            m.ring((x,4781-89*i,0),67,17,IRON,METAL,16,6,rx(90)@ry(i*90))
    with m.at((0,3941,0),rz(-1)):
        m.box((0,0,0), (4892,1092,172), DARK,WOOD,43)
        for i in range(-1,2):
            m.box((0,i*299,0), (4751,289,201), tint(BURNT,1+i*.086),WOOD,14,cuts=6)
        for side in SIDES:
            m.box((0,side*471,0),(4826,52,224),BRONZE,BRASS,12)
            m.box((side*2311,0,0),(111,1142,242),IRON,METAL,19)
            for z in SIDES:
                for y in (-348,348):
                    rivet(m,(side*2311,y,z*117),46,GOLD,z*Z)
                for y in (-256,256):
                    m.box((side*2068,y,z*102),(143,143,36),BRONZE,BRASS,9,rz(45))


def guildsign(m):
    # Three lap-jointed planks with an iron horseshoe nailed at either end.
    for i in range(-1,2):
        m.box((0,i*197,0),(4051,194,163),BEAM,WOOD,14,cuts=5)
    for s in SIDES:
        m.box((0,s*298,0),(4281,69,219),BRONZE,BRASS,14)
        m.box((s*2064,0,0),(158,743,222),CHAR,WOOD,14)
        a = np.linspace(-2.123,2.123,35)
        m.tube(xyz(s*1676+153*np.sin(a),18-191*np.cos(a),99),44,IRON,METAL,8,cap=True)
        for t in (a[0],-.9,0,.9,a[-1]):
            rivet(m,(s*1676+153*sin(t),18-191*cos(t),146),22,GOLD,Z)
