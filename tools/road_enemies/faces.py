"""Portraits in head space. Modelled sockets, scars, teeth and layered headgear."""

from math import cos, sin, tau

from features import ear, eye
from motion import rx, ry, rz
from pelt import curve, lock
from sculpt import BONE, FUR, GOLD, HIDE, HUMAN_EYE, LINEN, METAL, SKIN, WET, SIDES, Matrix, Vector, X, Y, Z, mix, path, radial, smooth
from stitch import (BRASS, BROWN, DARK, EDGE, IRON, MOSS, PALE, RED, STEEL, TAN, UMBER,
                    band, brooch, hull, studs, trim)


def portrait(f,rig,actor,rng):
    f.frame = Matrix.Translation(rig.joints["Head"])
    f.bind("Head",SKIN)
    if actor == "goblin":
        goblin(f,rng)
    else:
        human(f,actor=="bandit_archer",rng)
    f.frame = Matrix.Identity(4)


def spot(p,x,y,z,w,h,d):
    return smooth(1-((abs(p.x)-x)/w)**2-((p.y-y)/d)**2-((p.z-z)/h)**2)


def goblin(f,rng):
    skull = [
        (-.01,.026,.076,.073),(.018,.021,.118,.092),(.044,.018,.143,.105),
        (.074,.014,.168,.143),(.102,.006,.179,.153),(.14,-.003,.176,.161),
        (.179,-.012,.178,.168),(.216,-.021,.172,.158),(.257,-.029,.146,.136),
        (.282,-.035,.112,.107),(.298,-.037,.071,.071),(.307,-.038,.017,.024)]
    def shape(p,u,v):
        orbit = spot(p,.08,.134,.127,.074,.053,.141)
        p.y -= .044*orbit
        cheek = spot(p,.116,.127,.086,.073,.043,.088)
        p.y += .021*cheek
        p.x *= 1+.067*cheek
        p.y -= .009*smooth((v-.14)*1.5)*smooth((.262-p.z)*23)*cos(p.z*148+abs(u)*4)**8
        return p
    def pigment(p,u,v):
        earthen = mix("495529","87a852",.64+v*.39)
        c = mix(earthen,"b9bd5c",spot(p,.119,.139,.093,.076,.043,.123)*.79)
        c = mix(c,"373324",spot(p,.079,.13,.129,.088,.061,.14))
        return mix(c,"5b7138",smooth((p.z-.193)*9))
    hull(f,skull,pigment,62,4,shape=shape)
    for s,side in SIDES:
        f.bind("Head",SKIN)
        # Recessed eyes under a green bony ridge.
        eye(f,(s*.08,.14,.132),(s*.43,.897,.06),
            .047,.022,s*.016,"ffd945","211722","45602b",.48,1.14)
        arch = [(.012,.148,.156,.013),(.04,.159,.156,.021),(.072,.151,.172,.026),
                (.112,.132,.194,.024),(.146,.088,.214,.016),(.163,.032,.226,.003)]
        row = list(curve(arch,4))
        f.tube([(s*x,y,z) for x,y,z,r in row],[(r*.78,r) for x,y,z,r in row],
               [mix("678833","a9c155",min(1,x*8)) for x,y,z,r in row],12,across=Z)
        for i in range(10):
            t = rng.uniform(-.011,.007)
            start = Vector((s*.047,.177,.155+t))
            tip = Vector((s*rng.uniform(.126,.159),rng.uniform(.086,.119),.204+t))
            lock(f,start,tip,(s*.46,.89,.23),.007,.005,"3a3023","5c5232",kink=-.34*s)
        f.tube([(s*.038,.148,.11),(s*.069,.142,.093),(s*.107,.134,.093),
                (s*.141,.112,.114),(s*.155,.089,.129)],
               [.005,.009,.013,.012,.002],"9ca946",10)
        # A crease from the nostril to the pulled-back corner of the mouth.
        f.tube([(s*.047,.172,.094),(s*.078,.157,.082),(s*.111,.132,.076),
                (s*.14,.095,.074)],[.01,.012,.014,.003],
               ["607836","9bab58","829544","5f7637"],10)
        for i in range(9):
            x = rng.uniform(.098,.137)
            p = (s*x,.16-(x-.093)*.97,.103+rng.uniform(-.023,.008))
            f.oval(p,(.0022,)*3,"726134",6,4)
        f.bind("Ear."+side,SKIN)
        rim = [(-.107,-.077),(-.116,-.024),(-.107,.018),(-.05,.049),(.036,.073),
               (.127,.111),(.216,.165),(.198,.128),(.154,.057),(.105,-.002),
               (.045,-.061),(-.006,-.086),(-.057,-.091)]
        if s>0:
            rim[9:9] = [(.123,.024),(.077,.037),(.113,.012)]
        ear(f,(s*.206,-.009,.143),(s*.595,.79,.137),[(s*x,z) for x,z in rim],
            "6a873e","bec464","854435",ring=(11,.029) if s<0 else (12,.021))
        if s<0:
            for i in range(2):
                at = (s*(.298+.021*i),-.072-.015*i,.223+.014*i)
                f.hoop(at,(s*.87,.52,-.31),(.021,.022),.0052,"f3b84e",14)
    f.bind("Head",SKIN)
    nose = [(.065,.214,.009,.012),(.073,.21,.023,.024),
            (.087,.204,.039,.041),(.106,.195,.037,.048),(.125,.176,.026,.037),
            (.158,.149,.023,.029),(.19,.132,.018,.019)]
    hull(f,nose,lambda p,u,v: mix("bd8952","7d9945",smooth((p.z-.072)*18)),27,3)
    for s,_ in SIDES:
        f.oval((s*.032,.182,.087),(.023,.032,.019),"a5894c",13,9,rz(s*9))
        f.oval((s*.034,.207,.079),(.012,.007,.008),"3a251f",13,9,ry(-s*19))
    f.hoop((0,.236,.065),Y,(.023,.023),.0057,"dea54a",18)
    for s,_ in SIDES:
        f.tube(path((s*.005,.16,.169),(s*.014,.157,.194),(s*.037,.124,.219),8),
               [.002,.003,.004,.004,.005,.006,.004,.002,.001],"97a443",8)
    goblin_grin(f)
    crest(f,rng)


def goblin_grin(f):
    # The upper lip, gum and tusks follow the same arc when the jaw closes.
    f.bind("Head",WET)
    f.oval((0,.111,.048),(.144,.071,.046),"340e1c",21,9)
    for lower in [False,True]:
        f.bind("Jaw" if lower else "Head",SKIN)
        if lower:
            jaw = [(-.057,.106,.017,.026),(-.045,.102,.069,.061),
                   (-.02,.089,.097,.083),(.009,.083,.123,.107),
                   (.035,.074,.134,.098),(.068,.037,.129,.058)]
            hull(f,jaw,lambda p,u,v: mix("638536","a8b964",v*.77),24,2)
            f.oval((0,.121,.026),(.112,.064,.017),"71232a",18,7,kind=WET)
        def lip(u):
            return Vector((u*.143,.184-.085*u*u,(.018 if lower else .072)+u*u*(.049 if lower else .006)))
        line = [lip(j/16) for j in range(-16,17)]
        f.tube(line,[.006+.012*sin(tau*.5*j/32)**.56 for j in range(33)],
               "6a7034" if lower else "7c913f",12,across=Z)
        dz = 1 if lower else -1
        f.tube([p+Vector((0,-.005,.01*dz)) for p in line],.01,"40211d",8,across=Z,kind=WET)
        for i in range(13 if lower else 12):
            u = (i-6 if lower else i-5.5)*.136
            p = lip(u)+Y*.003
            length = (.041 if i%2==0 else .036)-.011*abs(u)
            if lower and i in (2,10):
                length = .103
                p.y += .013
                p.z -= .008
                f.spike(p,p+Vector((u*.044,.043,.069)),
                        p+Vector((u*.071,.02,length)),.02,
                        ["885131","ceb475","f5d992","fff3cd"],8,11,BONE,.66)
            else:
                f.spike(p,p+Vector((.004*u,.011,dz*length*.67)),
                        p+Vector((.012*u,.009,length*dz)),.0108,
                        ["9c7139","e9c985","fff3cb"],4,8,BONE)
    f.bind("Jaw",SKIN)
    f.oval((0,.151,-.016),(.057,.03,.032),"94ac51",13,8)


def crest(f,rng):
    """Copper-bound knot ending in a ragged, swept back tail."""
    f.bind("Head",FUR)
    base = Vector((0,-.064,.286))
    f.oval(base,(.093,.079,.031),"492528",17,8,rx(16))
    for k in range(42):
        a = tau*(k+.12)/42
        n = Vector((sin(a),cos(a),.3))
        start = base + Vector((.121*sin(a),.113*cos(a),-.051))
        lock(f,start,base+n*.044+Z*.046,n,.022,.015,"361d24","c74c2a",kink=-.55)
    band(f,base,base-Y*.023+Z*.068,(.062,.047),BRASS,GOLD,PALE)
    trim(f,(.322,-.073,.061,.061),.011,UMBER,HIDE)
    f.bind("Knot",FUR)
    root = base-Y*.021+Z*.054
    f.tube([root,root-Y*.047+Z*.072,root-Y*.138+Z*.086,root-Y*.214+Z*.044,
            root-Y*.251-Z*.041],[(.039,.042),(.065,.057),(.064,.049),(.046,.036),(.014,.01)],
           ["4a2023","85302a","a44225","a64126","cd5932"],13)
    for i in range(34):
        a = tau*i/34
        n = Vector((cos(a),sin(a),.3))
        start = root+n*.017
        end = root-Y*rng.uniform(.178,.314)+n*.082+Z*rng.uniform(-.115,.035)
        guide = root+Z*rng.uniform(.181,.239)+n*.095-Y*.126
        f.spike(start,guide,end,.023,["532223","8f3023","c34827","df7133"],9,6,FUR)


def human(f,archery,rng):
    skin = "ba7952" if archery else "bf8058"
    ridge = "d4936d" if archery else "d69667"
    beard = "382629" if archery else "43261d"
    skull = [
        (-.018,.049,.025,.041),(-.012,.03,.046,.069),(.011,.013,.067,.088),
        (.032,-.004,.081,.099),(.058,-.009,.087,.107),(.081,-.009,.094,.106),
        (.103,-.012,.098,.11),(.123,-.012,.096,.109),(.143,-.016,.098,.109),
        (.174,-.017,.1,.115),(.21,-.022,.094,.104),(.233,-.026,.08,.092),
        (.248,-.028,.051,.056),(.253,-.03,.026,.034)]
    def shape(p,u,v):
        socket = spot(p,.043,.09,.119,.047,.032,.09)
        cheek = spot(p,.056,.084,.093,.051,.032,.076)
        brow = spot(p,.039,.096,.144,.058,.024,.085)
        p.y += .011*cheek - .012*socket + .006*brow
        p.x *= 1+.056*cheek
        return p

    def pigment(p,u,v):
        eye_shadow = spot(p,.043,.091,.119,.056,.039,.075)
        flush = spot(p,.053,.085,.081,.058,.043,.061)
        c = mix(skin, "be634b",flush*.45)
        c = mix(c,"61332b",eye_shadow*.61)
        return mix(c,beard,.61*smooth((.065-p.z)*23)*max(.31,abs(u)))

    hull(f,skull,pigment,56,4,shape=shape)
    for s,side in SIDES:
        f.bind("Head",SKIN)
        normal = Vector((s*.305,.954,.03))
        at = Vector((s*.043,.088,.117))
        eye(f,at,normal,.019,.0069,s*.0026,"719c91" if archery else "ad7137",
            "492525","965340",.49,1.26,HUMAN_EYE)
        # Upper lid, crow's feet and a broad supraorbital ridge.
        ridge_line = [(.005,.086,.14,.012),(.021,.091,.137,.011),
                      (.042,.089,.139,.012),(.063,.075,.142,.012),(.083,.047,.145,.008)]
        ridge_line = list(curve(ridge_line,3))
        f.tube([(s*x,y,z) for x,y,z,r in ridge_line],
               [(r,r*.81) for x,y,z,r in ridge_line],skin,12,across=Z)
        for k in (-1,1):
            arc = path((s*.026,.091,.114),(s*.047,.091,.102),(s*.063,.081,.118),9)
            f.tube([p-Z*(.003+k*.0012) for p in arc],
                   [.0002+.00132*sin(tau*.5*i/9) for i in range(10)],
                   "945441" if k<0 else "ba7651",7)
        brow = path((s*.015,.105,.129),(s*.053,.101,.148),(s*.08,.061,.14),11)
        f.tube(brow,[.0029,.0055,.0067,.007,.007,.0065,.006,.005,.0046,.004,.003,.001],
               beard,9,kind=FUR)
        for i in range(31):
            j = int(rng.random()*9)
            a = brow[j]+Y*.005-Z*rng.uniform(.001,.007)
            b = brow[j+2]+Y*.006+Z*rng.uniform(-.002,.007)
            lock(f,a,b,normal,.002,.0016,"281b21","93573a",kink=rng.random()-.5)
        for i in range(16):
            p = rng.random()
            q = rng.random()
            x = .02+.041*p
            y = .096-(x-.023)**2*4.92
            f.oval((s*x,y,.071+.026*q),(.0009,)*3,"914d30",6,4)
        rim = [(-.017,-.029),(-.022,-.021),(-.019,.026),(-.006,.042),(.011,.041),
               (.022,.031),(.021,.008),(.014,-.021),(.003,-.037),(-.008,-.036)]
        ear(f,(s*.094,-.004,.095),(s*.89,.41,.014),[(s*x,y) for x,y in rim],
            skin,ridge,"83432f",ring=(8,.011) if not archery and s<0 else None)
    for s,_ in SIDES:
        f.tube(path((s*.008,.1,.132),(s*.012,.102,.149),(s*.008,.099,.174),7),
               [.0005,.0017,.003,.003,.0027,.002,.001,.0003],"b37050",7)
    if archery:
        # A diagonal notch across the exposed eyebrow.
        for start,end in [((.026,.102,.164),(.047,.094,.139)),((.056,.087,.102),(.071,.077,.081))]:
            f.tube(path(start,Vector(start).lerp(end,.5)+Y*.004,end,5),
                   [.0003,.001,.0017,.0016,.001,.0004],"c7765c",8)
    f.bind("Head",SKIN)
    rows = [(.064,.096,.005,.009),(.071,.103,.015,.022),(.08,.11,.018,.028),
            (.087,.111,.017,.03),(.097,.107,.013,.026),(.123,.091,.012,.018),
            (.148,.088,.009,.017)]
    hull(f,rows,lambda p,u,v: mix(skin,"c66544",smooth((.135-p.z)*19)),23,3)
    for s,_ in SIDES:
        f.oval((s*.015,.105,.077),(.013,.015,.011),skin,13,9,rz(s*12))
        f.oval((s*.014,.117,.072),(.009,.007,.003),"42201d",11,5,rx(16))
    if archery:
        veil(f)
        hood(f,rng)
    else:
        whiskers(f,rng)
        helmet(f)


def whiskers(f,rng):
    f.bind("Head",FUR)
    rows = [(-.085,.087,.014,.031),(-.068,.068,.046,.063),(-.04,.04,.077,.092),
            (-.009,.018,.093,.109),(.02,.012,.093,.108),(.052,-.007,.09,.092),
            (.075,-.02,.089,.057),(.107,-.02,.083,.05)]
    hull(f,rows,lambda p,u,v:mix("321e22","77412b",abs(u)*.86),26)
    # A scowling lower lip framed by two swept halves of a moustache.
    lip = path((-.046,.112,.031),(0,.148,.053),(.046,.112,.031),12)
    for i, (z,c,r) in enumerate([(0,"391d20",.006),(-.007,"9d5847",.006)]):
        f.tube([p+Z*z for p in lip],[.001+r*sin(tau*.5*j/12) for j in range(13)],
               c,9,kind=SKIN)
    for sign,_ in SIDES:
        f.tube([(sign*.004,.114,.058),(sign*.026,.126,.055),(sign*.049,.113,.043),
                (sign*.065,.096,.025),(sign*.072,.079,-.004)],
               [.011,.016,.018,.015,.005],"643221",11)
        for i in range(41):
            y = rng.uniform(.002,.021)
            start = Vector((sign*.008,.107+y,.063))
            tip = Vector((sign*rng.uniform(.047,.081),.12+y*.42,rng.uniform(-.008,.037)))
            mid = start.lerp(tip,.57)+Y*.028+Z*.01
            f.spike(start,mid,tip,.0046,["41211c","6f3320","984b26"],6,5,FUR)
        for i in range(77):
            a = .02+1.79*rng.random()
            x,y = sign*sin(a),cos(a)
            h = rng.random()
            z = .021 + (.043*abs(x) - .025*(1-h))
            start = Vector((x*.082,.018+y*.096,z))
            tip = Vector((x*(.038+.043*h),.046+y*.081,z-.086-rng.uniform(.009,.05)))
            if abs(x)<.46:
                start.z -= .015
                start.y += .014
                tip.y += .021
                tip.z -= rng.uniform(-.003,.022)
            lock(f,start,tip,(x,y,.04),.01,.012,"48241d",
                 mix("7b3b22","cc965b",rng.random()**3),kink=rng.uniform(-.65,.65))


def helmet(f):
    f.bind("Head",METAL)
    crown = [(.149,-.021,.114,.139),(.181,-.024,.119,.139),(.208,-.026,.112,.128),
             (.253,-.031,.083,.097),(.276,-.033,.056,.063),(.293,-.036,.016,.02)]
    hull(f,crown,IRON,30,3)
    trim(f,(.171,-.02,.124,.147),.039,STEEL,METAL)
    for h in (.151,.192):
        trim(f,(h,-.02,.125,.146),.0076,BRASS)
    studs(f,(.171,-.02,.124,.147),.0064,16,PALE)
    for a in radial(6):
        line = [(sin(a)*w,cy+cos(a)*d,z) for z,cy,w,d in list(curve(crown,3))[3:]]
        f.tube(line,.009,"9c7245",9,kind=GOLD)
    f.oval((0,-.036,.29),(.029,.031,.023),BRASS,11,6,kind=GOLD)
    # Nasal guard with a bright edge and a chased brass brow.
    guard = [(-.027,.124,.186),(-.013,.126,.142),(-.01,.139,.111),
             (-.018,.153,.083),(0,.153,.069),(.018,.153,.083),
             (.01,.139,.111),(.013,.126,.142),(.027,.124,.186)]
    f.plate(guard,Y,.014,STEEL,EDGE,.17)
    f.tube([(0,.14,.164),(0,.141,.129),(0,.161,.084)],
           [.006,.003,.006],BRASS,6,kind=GOLD)
    brooch(f,(0,.131,.174),.026)
    for s,_ in SIDES:
        cheek = [(s*x,y,z) for x,y,z in [(.09,.078,.16),(.101,.067,.129),(.079,.094,.104),
                                         (.066,.103,.042),(.086,.042,.016),(.111,-.006,.067),(.111,.008,.165)]]
        f.plate(cheek,(s*.77,.66,0),.014,IRON,STEEL,.134)
        f.tube(cheek[1:5],.004,BRASS,7,kind=GOLD)
        f.oval((s*.098,.077,.086),(.008,.01,.012),BRASS,8,5,kind=GOLD)
        f.tube([(s*.11,-.014,.16),(s*.11,-.055,.122),(s*.076,-.101,.075),
                (s*.054,-.113,.016)],[.016,.021,.034,.054],IRON,11,kind=METAL)


def veil(f):
    f.bind("Head",LINEN)
    def drape(p,u,v):
        p.z += smooth(v)*.04*(1.-abs(u)*1.21)
        p.y += .028*smooth(v*1.12)+.004*sin(137*p.z-5*u)
        p.y += .009*smooth((p.z-.051)*31)*smooth((v-.84)*7)
        return p
    rows = [(-.129,.017,.137,.124),(-.07,.028,.12,.099),(-.016,.021,.108,.103),
            (.011,.021,.102,.098),(.031,.01,.098,.104),(.053,.01,.1,.11)]
    hull(f,rows,lambda p,u,v:mix("4e1521","9e2931",.64+sin(111*p.z+8*u)*.31),
         42,5,shape=drape)
    for i in range(3):
        q = []
        for j in range(25):
            a = (j/12-1)*1.46
            z = .051-i*.029
            p = Vector((.1*sin(a),.011+.11*cos(a),z))
            q.append(drape(p,sin(a),cos(a)))
        f.tube(q,.0029 if not i else .005,"dc924a" if not i else "93242d",8)


def hood(f,rng):
    f.bind("Head",LINEN)
    # Continuous open hood swept from the fabric at the nape into the
    # pointed brow. The lining recedes into the arch, leaving a deep shadow.
    # Each row follows one fold from its position over the skull to the
    # edge at the face. The opening tapers to a point below the scarf.
    rows = [
        (.001,.184,.209, .001,.307),(.028,.158,.194, .037,.303),
        (.057,.134,.183, .074,.289),(.079,.111,.16, .109,.263),
        (.092,.087,.134, .135,.219),(.093,.095,.102, .144,.177),
        (.094,.103,.071, .142,.142),(.085,.124,.043, .152,.101),
        (.089,.132,.014, .16,.052),(.074,.141,-.013, .162,.009),
        (.068,.167,-.037, .172,-.038),(.041,.183,-.058, .174,-.081),
        (.012,.192,-.068, .112,-.129),(.001,.197,-.072, .001,-.15)]
    arc = [(s*x,y,z,s*w,h) for s,rev in ((-1,True),(1,False))
           for x,y,z,w,h in (rows[::-1] if rev else rows)]
    profiles = [
        # Crown scale, depth, fraction of the way to the opening, cloth and light.
        (.20,-.231,0.,"152a2d",.86),(.67,-.188,0.,"1d403b",.85),
        (.971,-.105,0.,"264e46",.92),(1.,-.052,0.,"235047",.95),
        (1.,.017,.041,"285549",1.),(1.,.067,.187,"2f604f",1.01),
        (1.01,.108,.49,"326555",.95),(1.025,.143,.722,"21483e",1.02),
        (1.103,.152,.88,"1a3835",.91),(1.08,.165,.921,"b7713c",.92),
        (1.09,.169,.947,"eba956",1.),(1.03,.168,.96,"224236",.98),
        (.997,.16,.982,"1c4438",.86),(1.,0.,1.,"163a35",.73),
        (1.,-.014,1.,"182e30",.87),(.845,-.076,.65,"141f25",.88),
        (.74,-.113,.22,"141f25",.82),(.16,-.156,0.,"151a22",.76)]
    rings = []
    for j,(scale,offset,u,c,glow) in enumerate(profiles):
        row = []
        for i,(x,y,z,w,h) in enumerate(arc):
            corner = Vector((x,y,z))
            axis = Vector((w,0,h-.091))
            warp = (.009*sin(2.42*i-.52*j)+.006*cos(4.98*i+.37*j))*smooth((12-j)/5)
            dome = Vector((0,offset,.091)) + axis*scale
            dome += axis.normalized()*warp
            p = dome.lerp(corner,u)
            if j>=14:
                p.y -= .014 if j==14 else .065
                p.x *= .966
            if j in (8,9,10,11,12):
                p.x *= 1+.08*(scale-.99)
                p.y += .005
            row.append(f.v(p,c,glow+warp*10))
        rings.append(row)
    f.bands(rings)
    # A short brass pin at the temple.
    brooch(f,(-.12,.096,.134),.018,(-.77,.68,0))
    for sign in (-1,1):
        for i in range(25):
            x = rng.uniform(.056,.097)
            p = Vector((sign*x,.041,.178+rng.uniform(-.005,.014)))
            lock(f,p,(sign*x*.91,.06,.122-.038*rng.random()),(sign*.25,1,0),
                 .006,.005,"251c22","633629",kink=sign*.41)
