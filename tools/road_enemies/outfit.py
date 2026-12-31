"""Costume layers and armour for the three road fighters."""

from math import cos, sin, tau

from motion import rx, ry, rz
from pelt import blend, curve, lock
from sculpt import BONE, FUR, GOLD, HIDE, LINEN, MAIL, METAL, SKIN, SIDES, Matrix, Vector, X, Y, Z, mix, path, radial, smooth
from stitch import (BRASS, BROWN, DARK, EDGE, IRON, MOSS, PALE, RED, STEEL, TAN, UMBER,
                    band, brooch, buckle, hull, strap, studs, tooth, trim)

GREEN = "759246"
LINING = "3b2027"


def dress(f, rig, actor, rng):
    small = actor == "goblin"
    archery = actor == "bandit_archer"
    for sign, side in SIDES:
        leg(f,rig,sign,side,small,archery)
        arm(f,rig,sign,side,small,archery)
    if small:
        scavenger(f,rng)
    else:
        jerkin(f,archery,rng)
    sash(f,small,archery)


def leg(f,rig,sign,side,small,archery):
    thigh,shin,foot = [name+"."+side for name in ("Thigh","Shin","Foot")]
    start,knee,ankle = [rig.joints[n] for n in (thigh,shin,foot)]
    trouser = "462e31" if small else "3b3234" if archery else "342939"
    # Blend the trouser into the hips. The waistband follows the pelvis.
    f.bind(thigh, LINEN)
    cloth = [start.lerp(knee,t) for t in (-.26,-.1,.15,.39,.69,.76,.83,.88,1.,1.16)]
    r = .099 if small else .113
    f.tube(cloth,[(r*t,r*t*1.14) for t in (.86,1,1,.97,.84,.88,.8,.86,.717,.59)],
           [mix(trouser,"a98466",t) for t in (.09,.16,.12,.08,.04,.16,.03,.13,.06,.02)],16,
           weights=["Hips",{"Hips":.5,thigh:.5},thigh,thigh,thigh,thigh,thigh,thigh,
                    {thigh:.51,shin:.49},shin])
    down = (ankle-knee).normalized()
    f.bind(shin,HIDE)
    if small:
        f.oval(knee,(.061,.068,.071),GREEN,12,8,kind=SKIN)
        f.tube([knee.lerp(ankle,t) for t in (0,.23,.49,.79,1,1.076)],
               [.064,.066,.059,.046,.048,.04],GREEN,14,kind=SKIN)
        band(f,knee-down*.029,knee+down*.056,(.079,.066),UMBER,HIDE,TAN)
        for i in range(5):
            p = knee.lerp(ankle,.32+.1*i)
            v = down + sign*((-1)**i)*Y*.19
            band(f,p-v*.018,p+v*.018,.072-i*.0046,
                 "b7986d" if sign>0 else "59332e",LINEN,"815745",11)
        if sign < 0:
            plate = [(-.06,.051),(.01,.08),(.072,.062),(.065,-.043),(.022,-.093),(-.057,-.037)]
            f.plate([knee+Vector((x,.074,z)) for x,z in plate],Y,.03,IRON,STEEL)
            brooch(f,knee+Y*.093,.027)
    else:
        f.tube([knee.lerp(ankle,t) for t in (0,.1,.25,.33,.41,.62,.75,.81,.886,1,1.1)],
               [.071,.072,.077,.081,.079,.065,.056,.063,.059,.061,.061],UMBER,16)
        band(f,knee+down*.059,knee+down*.132,(.091,.089),BROWN,HIDE,TAN)
        for q,r in [(.22,.094),(.644,.073),(.863,.067)]:
            p = knee.lerp(ankle,q)
            band(f,p-down*.019,p+down*.019,r,DARK,HIDE,"98603e")
            f.oval(p+sign*r*X,(.008,.012,.012),BRASS,8,5,kind=GOLD)
        if not archery:
            plate = [(-.067,.023),(-.024,.073),(.024,.073),(.067,.023),(.053,-.052),
                     (0,-.106),(-.053,-.052)]
            f.plate([knee+Vector((x,.082,z)) for x,z in plate],Y,.039,STEEL,EDGE)
            f.oval(knee+Y*.086,(.068,.033,.068),IRON,10,5,kind=METAL)
            brooch(f,knee+Y*.119,.027)
            shin_face = [(-.056,.042),(.056,.042),(.041,-.116),(0,-.169),(-.041,-.116)]
            f.plate([knee+Vector((x,.068+.28*z,z-.148)) for x,z in shin_face],
                    Y-.2*Z,.026,IRON,STEEL)
    f.bind(foot,SKIN if small else HIDE)
    f.frame = Matrix.Translation(ankle-Z*ankle.z)
    if small:
        hull(f,[(.001,.042,.065,.09),(.019,.046,.079,.11),(.059,.045,.079,.105),
                (.085,.023,.067,.083),(.127,0,.048,.058)],GREEN,16)
        for i in range(3):
            start = Vector((sign*(i-1)*.051,.138-i*.012,.029))
            f.oval(start,(.032,.053,.028),"8fa854",11,6,kind=SKIN)
            f.spike(start+Y*.018,start+Y*.052+Z*.012,start+Y*.078-Z*.017,.018,
                    ["47342d","ac8050","f7d29a"],kind=BONE)
        band(f,Z*.083,Z*.109,.062,UMBER,HIDE,TAN)
    else:
        hull(f,[(.001,.074,.071,.151),(.015,.074,.079,.155),(.034,.074,.078,.154),
                (.038,.074,.073,.15)],DARK,22,1)
        hull(f,[(.034,.073,.073,.149),(.058,.074,.075,.15),(.087,.057,.071,.141),
                (.105,.033,.062,.105),(.154,0,.059,.069)],UMBER,22,2)
        trim(f,(.036,.074,.077,.155),.009,"a06a43",HIDE)
        f.tube([(-.063,.073,.052),(-.048,.091,.085),(0,.111,.103),
                (.048,.091,.085),(.063,.073,.052)],.009,IRON if not archery else BROWN,8)
    f.frame = Matrix.Identity(4)


def arm(f,rig,sign,side,small,archery):
    upper,lower,palm = [name+"."+side for name in ("Arm","Forearm","Hand")]
    a,b,c = [rig.joints[n] for n in (upper,lower,palm)]
    w = .077 if small else .086 if archery else .099
    f.bind(upper,SKIN if small else LINEN)
    c1 = GREEN if small else MOSS if archery else RED
    groove = [a.lerp(b,t) for t in (-.17,-.05,.17,.34,.5,.61,.71,.83,.91,1.03)]
    sizes = [w*k for k in (.72,1.09,1.15,.99,1.,.992,.97,.82,.709,.628)]
    f.tube(groove,sizes,[mix(c1,DARK,i) for i in (.32,.08,.03,.13,.01,.09,.16,.05,.22,.14)],
           18,weights=[{"Chest":.52,upper:.48}]+[upper]*8+[{upper:.5,lower:.5}])
    f.oval(b,(w*.684,)*3,c1,12,7)
    if small:
        band(f,a.lerp(b,.47),a.lerp(b,.663),(.088,.082),UMBER,HIDE,"bb7245")
    else:
        band(f,a.lerp(b,.548),a.lerp(b,.744),(w*1.086,w),DARK if archery else STEEL,
             HIDE if archery else MAIL,BRASS)
        band(f,a.lerp(b,.8),a.lerp(b,.88),(w*.958,w*.821),BROWN,HIDE,TAN)
    if (small and sign>0) or (not small and not archery):
        shoulder(f,a,sign,small)
    f.bind(lower,SKIN if small else LINEN)
    f.tube([b.lerp(c,t) for t in (-.01,.16,.299,.4,.66,.82,.95,1.)],
           [w*t for t in (.643,.755,.766,.709,.527,.49,.49,.38)],c1,15)
    f.bind(lower,HIDE)
    band(f,b.lerp(c,.213),b.lerp(c,.818),(w*.847,w*.575),UMBER,HIDE,BRASS)
    for t in (.253,.516,.747):
        r = w*(1-t*.47)
        q = b.lerp(c,t)
        if t==.516 and archery and sign<0:
            continue
        band(f,b.lerp(c,t-.05),b.lerp(c,t+.05),r,BROWN if small or archery else IRON,
             HIDE if small or archery else METAL,TAN if archery else EDGE,12)
        f.oval(q+sign*X*r,(.009,.012,.012),BRASS,8,5,kind=GOLD)
    if small and sign<0:
        for i in range(3):
            start = b.lerp(c,.32+.184*i)+sign*X*.061
            f.spike(start,start-Y*.023+sign*X*.043,start+Z*.073+sign*X*.067,
                    .019,[IRON,STEEL,EDGE],kind=METAL)
    f.frame = Matrix.Translation(c)
    f.bind(palm,SKIN if small else HIDE)
    if small and sign<0:
        f.oval((0,.012,0),(.066,.081,.041),GREEN,12,7)
        for j in range(3):
            f.bind("Claw%d"%j,SKIN)
            x = j-1
            base = Vector((x*.032,.049,.004))
            nail = Vector((x*.055,.144-.014*abs(x),-.019))
            f.tube([base,base+Vector((x*.009,.046,.013)),nail],[.022,.02,.014],
                   [GREEN,"92a350","a8a359"],8)
            f.spike(nail,nail+Y*.024,nail+Y*.033-Z*.049,.013,
                    ["533c29","986d44","d9bf85"],kind=BONE)
        f.bind("Hand.L",SKIN)
        f.tube([(.031,.01,0),(.066,.042,-.021),(.067,.084,-.041)],
               [.029,.022,.015],GREEN,9)
        f.spike((.067,.084,-.04),(.069,.096,-.058),(.05,.101,-.071),
                .013,"c5a26f",kind=BONE)
    else:
        paint = GREEN if small else "402528" if archery else "492929"
        f.oval((sign*.025,-.014,0),(.034,.047,.061),paint,12,8)
        f.oval((0,-.032,0),(.044,.045,.047),paint,12,8)
        for i in range(3 if small else 4):
            h = (.034-i*.035) if small else (.04-i*.026)
            size = .02 if small else .0149
            line = [(sign*.036,-.018,h),(sign*.041,.016,h),(sign*.024,.037,h),
                    (-sign*.009,.039,h-.002),(-sign*.024,.019,h)]
            f.tube(line,[size*t for t in (.85,1.1,1,.93,.8)],
                   [paint,mix(paint,"cca377",.23),paint,paint,paint],9,across=Z)
            if small:
                f.oval((-sign*.013,.045,h),(.01,.005,.011),"aa854f",8,5,kind=BONE)
        f.tube([(0,-.034,.014),(-sign*.034,-.012,.045),(-sign*.035,.02,.053),(-sign*.006,.044,.036)],
               [.028,.022,.019,.016],paint,10)
    f.frame = Matrix.Identity(4)


def shoulder(f,a,sign,small):
    """Overlapping lames, with spikes on the goblin's salvaged pauldron."""
    f.frame = Matrix.Translation(a) @ ry(-sign*17)
    k = .925 if small else 1.08
    count = 2 if small else 3
    for i in range(count):
        z = (-.134+.056*i)*k
        r = (.122-.004*i)*k
        f.bind("Arm.R" if sign>0 else "Arm.L",METAL)
        hull(f,[(z,0,r*.91,r*1.079),(z+.01,0,r,r*1.14),(z+.049,0,r*.92,r*1.05),
                (z+.079,0,r*.74,r*.93)],IRON if small or i==0 else STEEL,20)
        trim(f,(z+.009,0,r*1.008,r*1.145),.011,BRASS)
        studs(f,(z+.025,0,r*.99,r*1.123),.0067,12,PALE)
    d = .096 if small else .147
    hull(f,[(d-.116,0,.114,.134),(d-.073,0,.126,.142),
            (d-.034,0,.114,.115),(d,0,.079,.078),(d+.014,0,.027,.025)],
         IRON,22,2)
    trim(f,(d-.077,0,.13,.146),.018,BRASS)
    if small:
        for i in range(3):
            foot = Vector((.096-.042*i,0,d-.046+i*.016))
            tip = foot + Vector((.132-.041*i, -.017, .103+.016*i))
            f.oval(foot,(.039,.042,.027),BRASS,10,6,kind=GOLD)
            f.spike(foot,foot.lerp(tip,.6)+Y*.011,tip,.037,
                    ["8d5832","d5a367","f9d99d","ffedd4"],kind=BONE)
    f.frame = Matrix.Identity(4)


def scavenger(f,rng):
    f.bind("Hips",LINEN)
    hull(f,[(.487,-.023,.133,.132),(.544,-.012,.179,.154),(.609,0,.172,.158),
            (.689,.008,.156,.141)],"49302e")
    f.bind("Chest",SKIN)
    weights = lambda p,u,v: blend([(.605,"Hips"),(.764,"Spine"),(.867,"Chest")],p.z)
    torso = [(.617,0,.14,.133),(.711,.012,.141,.129),(.759,.018,.132,.117),
             (.838,.036,.171,.124),(.909,.05,.214,.135),(.949,.05,.189,.119),(.984,.064,.109,.081)]
    def ribs(p,u,v):
        if v>0:
            p.y += .017*v*abs(sin(4*u))*smooth((p.z-.728)*8)
            p.y -= .012*v*abs(cos(51*p.z))*smooth((.907-p.z)*11)
        return p
    hull(f,torso,lambda p,u,v: mix("4a6b3b","a4b958",v*.64+.17),30,4,weights,ribs)
    f.tube([(0,.04,.901),(0,.093,.987),(0,.159,1.083)], [.11,.106,.133],
           GREEN,13,weights=["Chest","Neck","Head"])
    # Wide hide strap crossing the chest. Let it twist with the abdomen.
    for sign in (-1,1):
        a,b,c = ((.164,.061,1.),(.038,.342,.822),(-.139,.104,.691)) if sign>0 else (
            (.164,.061,1.),(.036,-.207,.862),(-.139,-.086,.679))
        line = path(a,b,c,16)
        strap(f,line,.088,UMBER,TAN,across=X*sign,
              weights=[weights(p,0,0) for p in line])
    for i in range(3):
        q = Vector((.094-i*.027,.185,.921-i*.026))
        f.oval(q,(.009,.008,.009),BRASS,8,4,kind=GOLD)
    # A string of trophies from an old hunt.
    cord = path((.169,.1,.979),(0,.343,.759),(-.167,.133,.982),16)
    f.tube(cord,.009,DARK,7,kind=HIDE)
    for i in (4,6,8,10,12):
        tooth(f,cord[i],.091-.009*abs(i-8),1 if i<8 else -1)
    f.bind("Hips",LINEN)
    for k in range(11):
        a = tau*k/11
        length = rng.uniform(.151,.234) if k else .296
        f.frame = rz(-a)
        f.plate([(-.066,.136,.66),(.066,.136,.66),(.061,.191,.66-length*.71),
                 (.034,.203,.66-length*.67),(.013,.218,.66-length),
                 (-.053,.196,.66-length*.79)],Y,.018,
                RED if k%2==0 else LINING,"c35a31",.09,LINEN)
    f.frame = Matrix.Identity(4)
    for z in (.48,.535):
        f.plate([(-.026,.208,z+.026),(0,.218,z),(.026,.208,z+.026),
                 (.021,.209,z), (0,.219,z-.03),(-.021,.209,z)],Y,.006,BRASS,PALE)


def jerkin(f,archery,rng):
    # A padded skirt under the coat, split across the fronts of the thighs.
    f.bind("Hips",LINEN)
    hue = MOSS if archery else RED
    hull(f,[(.875,-.002,.177,.153),(.912,-.008,.206,.175),(.968,0,.204,.163),
            (1.052,.008,.183,.141)],"3c2c32")
    for sign,side in SIDES:
        f.bind("Thigh."+side,LINEN if archery else MAIL)
        a = Vector((.106*sign,0,.969))
        b = a + Vector((sign*.019,.017,-.169))
        f.frame = Matrix.Translation(a)
        # Split hem and a strapped panel over the outside of each thigh.
        hull(f,[(-.207,.016,.112,.132),(-.172,.012,.123,.144),(-.102,.008,.12,.143),
                (-.034,0,.109,.131),(.016,0,.102,.127)],hue if archery else "596877",19,2)
        trim(f,(-.191,.016,.124,.144),.022,UMBER,HIDE)
        trim(f,(-.191,.016,.126,.146),.006,TAN,GOLD)
        f.frame @= rz(-sign*26)
        tabs = 1 if archery else 3
        for i in range(tabs):
            top = .023-i*.066
            y = .155+i*.006
            f.plate([(x,t+y,z+top) for x,t,z in [
                (-.083,-.026,0),(.083,-.026,0),(.074,-.005,-.078),
                (.041,.002,-.1),(0,.009,-.114),(-.061,.001,-.086)]],
                Y,.022,BROWN if archery else IRON,TAN if archery else STEEL,.125,
                HIDE if archery else METAL)
            for x in (-.053,.053):
                f.oval((x,y-.006,top-.026),(.008,.009,.008),BRASS,8,4,kind=GOLD)
        f.frame = Matrix.Identity(4)
    f.bind("Chest",HIDE)
    body = [(.913,0,.208,.18),(.972,.002,.21,.172),(1.069,0,.178,.134),
            (1.172,0,.165,.131),(1.252,0,.186,.139),(1.347,0,.217,.151),
            (1.42,.006,.243,.164),(1.471,0,.246,.152),(1.533,0,.16,.122),(1.56,0,.101,.098)]
    weights = lambda p,u,v: blend([(1.031,"Hips"),(1.179,"Spine"),(1.353,"Chest")],p.z)
    def shaping(p,u,v):
        if v > 0.:
            p.y += v*abs(sin(u*4))*.018*smooth((p.z-1.25)*8)
        return p
    def quilt(p,u,v):
        top = smooth((p.z-1.19)*4)
        return mix("512f26",hue if archery else "733b2b",top)
    hull(f,body,quilt,30,3,weights,shaping)
    for i,(z,w,d) in enumerate([(1.117,.181,.151),(1.202,.184,.153),(1.28,.208,.166),
                                (1.37,.235,.185)]):
        f.bind("Spine" if i<2 else "Chest",HIDE)
        if i==3 and archery:
            continue
        half = .062
        # The edge overlaps the row below. Stagger rivets along the ribs.
        hull(f,[(z-half,0,w,d),(z-.03,0,w-.002,d-.001),
                (z+.043,0,w-.006,d-.005),(z+half,0,w-.012,d-.01)],
             mix("3d2424" if archery else "382831","7a4132",.22*i),32,2)
        trim(f,(z-half+.009,0,w+.003,d+.003),.011,"b57545",HIDE)
        for t in range(14):
            angle = tau*(t+.5*(i%2))/14
            f.oval((sin(angle)*w,cos(angle)*d,z-.023),(.0062,)*3,BRASS,7,4,kind=GOLD)
    f.bind("Chest",LINEN)
    f.tube([(0,.006,1.458),(0,.009,1.577),(0,.039,1.678)],
           [.108,.095,.105],"664039",15,weights=["Chest","Neck","Head"],kind=SKIN)
    for sign in ([1] if archery else [-1,1]):
        line = path((sign*.182,.05,1.511),(sign*.13,.243,1.49),
                    (-sign*.006,.201,1.317),9)
        line += path(line[-1],(-sign*.131,.165,1.213),(-sign*.162,.101,1.058),8)[1:]
        strap(f,line,.065,BROWN,TAN,across=-X,weights=[weights(p,0,0) for p in line])
        strap(f,path((sign*.182,.05,1.511),(sign*.041,-.348,1.39),
                     (-sign*.157,-.099,1.091)),.063,UMBER,TAN)
    if archery:
        # The short shoulder mantle leaves the quiver and draw arm free.
        hull(f,[(1.416,-.074,.243,.126),(1.456,-.033,.277,.137),
                (1.506,-.029,.249,.163),(1.571,-.01,.162,.137),
                (1.612,0,.13,.117)],"244b47",28,2)
        brooch(f,(-.136,.174,1.432),.035)
    else:
        f.bind("Chest",FUR)
        # A single pelt follows the collar. Sweep light-tipped clumps over
        # the strap roots, with shorter locks beneath the beard.
        f.hoop((0,-.021,1.533),Z+X*.137,(.193,.141),.046,"493335",36,FUR)
        for i in range(62):
            a = (i+.27*rng.random())*tau/62
            n = Vector((sin(a),cos(a),.16))
            p = Vector((.209*n.x,.154*n.y-.012,1.538+.028*sin(a)))
            for k in range(3):
                t = (k-1)*.025
                b = p + Vector((t*cos(a),-t*sin(a),.034))
                length = 1 - .57*smooth((abs(n.y)-.24)*1.62)
                tip = b + n*rng.uniform(.076,.124)*length-Z*rng.uniform(.103,.204)*length
                lock(f,b,tip,n,.031,.021,"433236",mix("644839","c2a079",rng.random()),kink=.39*sin(i*3))
        f.bind("Chest",LINEN)
        # A split rear cloak with a separately animated lower hem.
        for sign,_ in SIDES:
            guide = [(-.086,1.535,.17),(-.172,1.474,.167),(-.207,1.379,.131),
                     (-.212,1.219,.126),(-.246,1.004,.139),(-.282,.837,.151),(-.314,.719,.117)]
            linen = []
            for j,(y,z,w) in enumerate(curve(guide,3)):
                r = []
                for i in range(22):
                    t = tau*i/22
                    x = sign*(.108 + w*sin(t))
                    q = Vector((x,y+.012*cos(t)+.018*sin(52*x+z*2),z))
                    q.z -= .066*sin(t)**2*smooth((.914-z)*6)
                    r.append(f.v(q,RED if abs(cos(t))>.14 else TAN,
                                 .81+.16*sin(56*x),blend([(1.02,"Hem"),(1.351,"Chest")],z)))
                linen.append(r)
            f.bands(linen)
    f.bind("Chest",LINEN)
    brooch(f,(0,.211,1.317),.045)
    # Red cloth is common to both bandits.
    layers = [(1.449,.002,.237,.156),(1.466,.007,.245,.173),
              (1.493,.012,.191,.167),(1.512,.017,.19,.172),
              (1.531,.022,.165,.161),(1.545,.025,.166,.167),
              (1.567,.021,.149,.143),(1.584,.019,.138,.133),
              (1.591,.018,.123,.119)]
    def fold(p,u,v):
        p.z += u*.027-.029*v + sin(48*p.z+6*u)*.008
        p.y += .018*v*abs(u)
        return p
    if archery:
        layers = [(z-.021,y-.006,a*1.07,d*1.08) for z,y,a,d in layers]
    hull(f,layers,lambda p,u,v: mix("611a25","b73533",.63+.29*sin(147*p.z-7*u)),
         42,3,shape=fold)


def sash(f,small,archery):
    f.bind("Hips",HIDE)
    z,w,d = (.675,.173,.162) if small else (1.046,.208,.18)
    hull(f,[(z-.059,0,w+.011,d+.007),(z,0,w,d),(z+.054,0,w-.004,d-.007)],
         "542f29",24)
    trim(f,(z-.047,0,w+.014,d+.011),.016,TAN,HIDE)
    trim(f,(z+.04,0,w+.003,d+.001),.012,TAN,HIDE)
    studs(f,(z,0,w+.012,d+.009),.008,16)
    buckle(f,(0,d+.014,z),.041)
    # Drawstring purse on a hip loop.
    sign = -1 if small else 1
    f.frame = Matrix.Translation(Vector((sign*(w+.021),.054,z-.085))) @ rz(-sign*64)
    f.oval((0,0,-.013),(.084,.057,.091),BROWN,15,9,kind=HIDE)
    f.oval((0,.034,.033),(.077,.037,.051),UMBER,12,7,kind=HIDE)
    band(f,(0,0,.061),(0,0,.107),(.043,.029),TAN)
    brooch(f,(0,.069,.021),.019)
    f.frame = Matrix.Identity(4)
    if small:
        f.frame = Matrix.Translation(Vector((.119,.135,.631))) @ rz(-34) @ ry(-9)
        f.oval((0,0,0),(.059,.044,.058),"e8c49b",14,9,kind=BONE)
        for s,_ in SIDES:
            f.oval((s*.024,.037,-.004),(.019,.007,.022),"332329",11,6,ry(-s*29))
            tooth(f,(s*.014,.024,-.032),.038,s)
        f.oval((0,.041,-.025),(.007,.005,.012),DARK,8,5)
        f.frame = Matrix.Identity(4)
    elif archery:
        # A smaller kit on the bow side.
        f.frame = Matrix.Translation(Vector((-.153,.134,z-.062))) @ rz(46)
        f.plate([(-.077,0,-.061),(.078,0,-.061),(.075,0,.072),(-.076,0,.072)],
                Y,.092,UMBER,TAN,kind=HIDE)
        buckle(f,(0,.049,0),.021)
        f.frame = Matrix.Identity(4)
