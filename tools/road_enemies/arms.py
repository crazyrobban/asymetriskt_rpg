"""Two blades, an iron-rimmed buckler and the draw of the bandit's yew bow."""

from math import cos, sin, tau

from motion import rx, ry, rz
from outlaws import LENGTH, REST, STRING
from pelt import blend, curve
from sculpt import BONE, GOLD, HIDE, LINEN, METAL, SIDES, WOOD, Matrix, Vector, X, Y, Z, mix, radial
from stitch import BRASS, BROWN, DARK, EDGE, IRON, PALE, RED, STEEL, TAN, UMBER, band, brooch


def equip(f,rig,actor,rng):
    if actor == "bandit_archer":
        f.bind("Hand.L")
        f.frame = Matrix.Translation(rig.joints["Hand.L"])
        bow(f)
        f.bind("Arrow")
        f.frame = Matrix.Translation(rig.joints["Arrow"])
        arrow(f,LENGTH)
        f.frame = Matrix.Identity(4)
        quiver(f)
    else:
        f.bind("Hand.R")
        f.frame = Matrix.Translation(rig.joints["Hand.R"])
        blade(f,actor=="goblin")
        if actor == "bandit":
            f.bind("Hand.L")
            f.frame = Matrix.Translation(rig.joints["Hand.L"])
            buckler(f,rng)
    f.frame = Matrix.Identity(4)


def blade(f,small):
    # Rows (z, back, cutting edge, ridge bevel). A few nicks in the edge
    # tell the two weapons apart even when they're seen in silhouette.
    if small:
        outline = [
            (.088,-.03,.026,.008),(.132,-.064,.079,.014),(.165,-.077,.095,.013),
            (.22,-.076,.103,.015),(.237,-.079,.077,.014),(.245,-.082,.104,.015),
            (.314,-.097,.097,.016),(.367,-.11,.092,.017),(.391,-.094,.088,.017),
            (.4,-.115,.086,.016),(.438,-.127,.075,.016),(.444,-.128,.054,.016),
            (.463,-.135,.069,.015),(.511,-.149,.045,.013),(.539,-.155,.017,.013),
            (.587,-.162,-.054,.01),(.642,-.163,-.158,.002)]
    else:
        outline = [
            (.098,-.042,.042,.008),(.141,-.046,.048,.009),(.201,-.045,.047,.01),
            (.403,-.042,.044,.009),(.605,-.055,.046,.008),(.612,-.056,.039,.008),
            (.632,-.06,.044,.008),(.742,-.083,.028,.007),(.807,-.104,.006,.007),
            (.848,-.116,-.014,.005),(.9,-.127,-.048,.005),(.982,-.136,-.134,.001)]
    rings = []
    for z,b,e,h in outline:
        row = []
        for u,w,c in [(-.14,0,STEEL),(-1,.11,IRON),(-1,.24,IRON),(-.56,.31,DARK),
                      (-.83,.4,IRON),(-1,.44,STEEL),(-.61,.8,STEEL),(-.16,.93,EDGE),
                      (0,1,"f2f4ed"),(.16,.93,EDGE),(.61,.8,STEEL),(1,.44,STEEL),
                      (.83,.4,IRON),(.56,.31,DARK),(1,.24,IRON),(1,.11,IRON),(.14,0,STEEL)]:
            row.append(f.v((u*h,b+(e-b)*w,z),c,.86+z*.22,kind=METAL))
        rings.append(row)
    f.bands(rings)
    if small:
        # A forged spine with broken teeth on the back of the blade.
        for j in range(3):
            z = .215+j*.088
            y = -.069-.014*j
            f.plate([(0,y+.016,z-.033),(0,y-.037,z-.014),(0,y-.061,z+.04),(0,y,z+.024)],
                    X,.022,IRON,STEEL)
        for j in range(3):
            z = .182+.111*j
            y = -.039-j*.011
            band(f,(-.019,y,z),(.019,y,z),.012,BRASS,GOLD,PALE,8,Z)
        for sign,_ in SIDES:
            f.plate([(sign*.012,y,z) for y,z in
                     [(-.012,.192),(.03,.259),(.008,.249),(.008,.385),(-.019,.455),
                      (-.014,.324),(-.041,.344)]],X,.002,"bb5331","eba35e",kind=GOLD)
    else:
        for sign,_ in SIDES:
            for z in [.21,.268,.317]:
                f.plate([(sign*.01,y,h+z) for y,h in
                         [(-.025,.002),(-.012,.025),(.001,.002),(-.012,-.02)]],
                        X,.003,BRASS,PALE,kind=GOLD)
    band(f,-Z*.17,Z*.114,.021,UMBER,HIDE,TAN)
    for i in range(12):
        p = Z*(-.143+.021*i)
        f.hoop(p,Y*.16+Z,(.022,.022),.0033,TAN if i%4==0 else BROWN,10,HIDE)
    lower = -.157 if small else -.172
    band(f,Z*lower,Z*(lower+.037),(.036,.024),BRASS,GOLD,PALE,10)
    f.oval((0,0,lower-.014),(.031,.035,.034),IRON,10,5,kind=METAL)
    if small:
        f.hoop((0,0,-.214),X,(.042,.038),.008,BRASS,12)
        hand_guard = [(0,-.13,.061),(0,-.104,.069),(0,-.061,.078),(0,0,.088),
                      (0,.067,.092),(0,.111,.11),(0,.126,.136)]
    else:
        hand_guard = [(0,-.186,.038),(0,-.163,.056),(0,-.125,.081),(0,0,.113),
                      (0,.121,.113),(0,.144,.082),(0,.151,.006),(0,.125,-.076),
                      (0,.061,-.133),(0,0,-.158)]
    f.tube(hand_guard, [.019,.016,.018,.036,.018,.016]+[.011]*(len(hand_guard)-6),
           BRASS,10,kind=GOLD)
    f.oval((0,0,.105),(.034,.064,.043),IRON,8,4,kind=METAL)
    for sign,_ in SIDES:
        f.oval((sign*.031,0,.113),(.009,.028,.028),BRASS,9,5,kind=GOLD)
        f.oval((sign*.036,0,.113),(.009,.016,.016),"de622a",8,5,kind=GOLD)


def buckler(f,rng):
    # Handle, planks conforming to a shallow dish, iron hoop and dome.
    band(f,(0,0,-.154),(0,0,.154),.022,BROWN,HIDE,TAN)
    for sign in (-1,1):
        f.tube([(0,0,sign*.109),(0,.017,sign*.134),(0,.114,sign*.145)],
               .019,IRON,8,kind=METAL)
    def depth(r):
        return .156-.81*r*r
    for j in range(8):
        x1 = (j-4)*.060+.0009
        x2 = x1+.0582
        rings = []
        color = mix("472e2c","994632",rng.random())
        for i in range(5):
            x = x1+(x2-x1)*i/4
            height = (.241**2-x*x)**.5
            row = []
            for side in (-1,1):
                for v in range(13):
                    z = height*(v-6)/6*side
                    y = depth((x*x+z*z)**.5)-(.026 if side<0 else .002)
                    trim = 1 if i not in (0,4) else .7
                    row.append(f.v((x,y,z),color,trim,kind=WOOD))
            rings.append(row)
        f.bands(rings)
    for r,wire,col,kind in [(.227,.017,STEEL,METAL),(.235,.012,IRON,METAL),(.21,.006,BRASS,GOLD),
                            (.101,.012,IRON,METAL),(.092,.007,BRASS,GOLD)]:
        f.hoop((0,depth(r),0),Y,(r,r),wire,col,40,kind)
    for a in radial(16):
        f.oval((.223*cos(a),.132,.223*sin(a)),(.008,.009,.008),PALE,8,5,kind=GOLD)
    f.oval((0,.149,0),(.096,.065,.096),STEEL,22,10,rx(90),kind=METAL)
    for sign, side in SIDES:
        for x,z in [(sign,0),(0,sign)]:
            corners = [(x*u-z*v,.18-.274*u,z*u+x*v)
                       for u,v in [(.083,-.033),(.195,-.013),(.216,0),(.195,.013),(.083,.033)]]
            f.plate(corners,Y,.011,IRON,STEEL)
    brooch(f,(0,.211,0),.043)


def bow(f):
    band(f,-Z*.129,Z*.129,.021,DARK,HIDE,TAN)
    for i in range(11):
        f.hoop((0,0,.102-i*.02),Z+Y*.1,(.02,.02),.003,BROWN,8,HIDE)
    f.oval(REST-Y*.009-Z*.011,(.013,.028,.01),BRASS,10,5,kind=GOLD)
    for s, name in ((1,"High"),(-1,"Low")):
        # A recurved stave bending around its thick grip. The centre
        # of the string is a separate joint driven by the draw hand.
        line = [(.064,0,.019),(.092,.01,.03),(.13,.027,.026),(.191,.054,.024),
                (.241,.064,.022),(.284,.063,.021),(.35,.052,.019),(.419,.027,.017),
                (.499,-.026,.015),(.565,-.104,.014),(.619,-.145,.013),(.67,-.156,.009),
                (.712,-.146,.011),(.735,-.127,.006)]
        spans = [(.128,"Hand.L"),(.45,name)]
        profiles = list(curve(line,3))
        w = [blend(spans,z) for z,y,r in profiles]
        f.tube([(0,y,s*z) for z,y,r in profiles],
               [(r,r*.71) for z,y,r in profiles],"7e4427",12,weights=w,kind=WOOD)
        for x in (-1,1):
            f.tube([(r*x*.8,y+r*.25,s*z) for z,y,r in profiles],
                   [r*.19 for z,y,r in profiles],"dbac66",6,weights=w,kind=BONE)
        center = [(0,y,s*z) for z,y,r in line]
        for i in [1,2,7,9,11]:
            a,b = map(Vector,center[i:i+2])
            f.bind(w[3*i],GOLD)
            band(f,a,a.lerp(b,.382),line[i][2]*1.153,
                 UMBER if i%2 else BRASS,HIDE if i%2 else GOLD,PALE)
        end = Vector(center[11])
        f.tube([end,STRING],.0034,"eee1bf",6,weights=[name,"Nock"],kind=LINEN)
        f.bind("Hand.L")
    f.bind("Nock")
    band(f,STRING-Z*.029,STRING+Z*.027,.0057,BROWN,HIDE,PALE,8)


def arrow(f,length):
    # Origin at point, shaft trailing along local -Y.
    f.tube([-length*Y,-.05*Y],.0084,"d59952",8,kind=WOOD)
    band(f,-.118*Y,-.082*Y,.0098,RED,LINEN,TAN,9)
    f.tube([-.094*Y,-.074*Y,-.069*Y,-.049*Y,Y*.0001],
           [.008,.011,(.029,.007),(.022,.009),.0014],
           [IRON,IRON,STEEL,EDGE,STEEL],8,kind=METAL)
    for a in radial(3):
        q = cos(a)*Z+sin(a)*X
        f.plate([Y*(y-length)+q*r for y,r in [(.012,.006),(.002,.032),(.061,.035),(.149,.006)]],
                Y.cross(q),.0032,"af3236","da8055",kind=LINEN)
    band(f,-Y*length,-Y*(length-.021),.0094,TAN,HIDE,PALE,8)


def quiver(f):
    f.bind("Chest")
    axis = Vector((.44,-.027,.898)).normalized()
    mouth = Vector((.205,-.176,1.539))
    base = mouth - axis*.596
    band(f,base,mouth,(.071,.098),UMBER,HIDE,TAN)
    band(f,base-axis*.027,base+axis*.033,.079,IRON,METAL,BRASS)
    band(f,mouth-axis*.047,mouth,.106,BROWN,HIDE,BRASS)
    f.tube([mouth,mouth+axis*.003],.09,DARK,21,kind=HIDE)
    for i,a in enumerate(radial(7)):
        at = X*cos(a)+Y*sin(a)
        end = mouth + .057*at + axis*(.207+.038*sin(4*a))
        tangent = (axis+at*.126).normalized()
        f.frame = Matrix.Translation(end-tangent*.313) @ Y.rotation_difference(-tangent).to_matrix().to_4x4()
        arrow(f,.313)
    f.frame = Matrix.Identity(4)
