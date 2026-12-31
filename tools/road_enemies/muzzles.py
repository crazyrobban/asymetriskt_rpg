"""Layered brows, muzzle, teeth and whiskers, all relative to the head joint."""

from math import cos, sin, tau

from features import ear, eye
from motion import rx, ry, rz
from pelt import coat, curve, lock
from sculpt import BONE, FUR, SKIN, WET, SIDES, Matrix, Vector, Y, Z, mix, path, smooth

# Ellipses along the ridge of the skull, narrowed at the bridge of the nose.
WOLF_HEAD = [
    (-.14, .041, .093, .102), (-.075,.061,.17,.165), (.02,.06,.192,.191),
    (.095,.054,.19,.177), (.172,.042,.177,.153), (.219,.027,.154,.118),
    (.268,.014,.121,.087), (.323,.002,.107,.081), (.378,-.012,.108,.082),
    (.426,-.03,.095,.075), (.461,-.045,.066,.056)
]
RAT_HEAD = [
    (-.08,.009,.12,.101), (.015,.021,.162,.148), (.093,.019,.153,.143),
    (.149,.011,.133,.123), (.2,-.003,.104,.091), (.26,-.028,.081,.071),
    (.314,-.052,.062,.047), (.337,-.07,.037,.025)
]


def muzzle(f, rig, rat, rng):
    f.frame = Matrix.Translation(rig.joints["Head"])
    f.bind("Head", FUR)
    if rat:
        rat_mask(f, rng)
    else:
        wolf_mask(f, rng)
    jaws(f, rat)
    f.frame = Matrix.Identity(4)


def wolf_mask(f, rng):
    def markings(p, u, h):
        white = smooth((-h + .13*cos(26*p.y) - .16)*2)
        blaze = smooth((.5 - abs(u) - .24*sin(19*p.y))*1.68)*smooth((h-.2)*2)
        c = mix("495161", "262e42", smooth(h*1.72))
        orbit = smooth((.111-abs(p.y-.208))/.055) * smooth((abs(p.x)-.02)*20)
        orbit *= smooth((.116-abs(p.z-.067))/.065)
        return mix(mix(mix(c,"949897",blaze), "e1d3b6", white), "1c1b27", orbit)

    def orbit(p,u,h):
        # The orbit rises into the cranial ridge and pinches the bridge.
        amount = smooth((p.y-.105)/.07) * smooth((.325-p.y)/.088)
        amount *= smooth((abs(p.x)-.03)/.084) * smooth((.124-abs(p.z-.067))/.072)
        p.x *= 1 - amount*.267
        p.z -= .016*amount
        return p
    coat(f, WOLF_HEAD, markings, lambda *_: "Head", 44, 5, orbit)
    for s, side in SIDES:
        f.bind("Head", FUR)
        # Muscular cheek breaking away into three swept tufts behind the eye.
        f.oval((s*.119,.059,-.012),(.076,.124,.099),"636a77",16,10,rx(-12))
        for k in range(12):
            t = k/11
            lock(f, (s*.109,.186,.035-.118*t), (s*(.226+.041*t),.002,.073-.209*t),
                 (s,.7,.1),.023,.017,mix("3e4351","aeb3a8",t),
                 mix("7d858f","ddcfbc",t),kink=.39*sin(k*7))
        for i in range(22):
            p = rng.random()
            q = rng.random()
            start = Vector((s*(.138+.032*q), .17 - .12*q, .082-.164*p))
            end = Vector((s*(.251+.068*q-.03*p), -.03-.142*q, .053-.25*p))
            lock(f, start, end, (s,.7,.038), rng.uniform(.03,.064), rng.uniform(.018,.034),
                 mix("30394e","999793",p), mix("76818c","f2e3c9",p), kink=q-.5)
        # Lower mask and whisker pads.
        f.oval((s*.057,.338,-.056),(.068,.102,.056),"c1b59c", 14,8,rx(-14))
        lip = [(0,.455,-.096),(.03,.452,-.097),(.071,.419,-.098),(.11,.353,-.082),
               (.123,.292,-.073),(.146,.22,-.071),(.16,.159,-.075)]
        f.tube([(s*x,y,z) for x,y,z in curve(lip,3)],
               [v[0] for v in curve([(.016,),(.019,),(.021,),(.024,),(.021,),(.017,),(.004,)],3)],
               "261d27", 10)
        for i in range(7):
            y = .326 + rng.random()*.071
            x = .118 - (y-.34)**2*6
            h = -.066 + .044*rng.random()
            p = Vector((s*x,y,h))
            f.oval(p,(.004,.006,.004),"4a4240",6,4)
            end = p+Vector((s*(.088+rng.random()*.06), -.102*rng.random(), rng.uniform(-.06,.062)))
            f.spike(p,p.lerp(end,.66)+Z*.011,end,.00186,"b8b2a1",n=3,sides=4)
        # Tear line, orbital arch and luminous amber irises.
        n = Vector((s*.634,.773,.21))
        eye(f, (s*.132,.216,.062), n, .052,.029,s*.018,"ffaf23","15111b","322b33",.49,1.04)
        # The dark mask follows the slant of the eye, fanning out into
        # pale broken tips at the temple.
        arch = [(.027,.222,.085,.014,.025),(.074,.224,.098,.021,.032),
                (.131,.186,.131,.035,.038),(.165,.144,.146,.034,.038),
                (.165,.100,.172,.028,.022),(.145,.044,.185,.008,.01)]
        brow = list(curve(arch, 4))
        rings = f.tube([(s*x,y,z) for x,y,z,_,_ in brow],[(h,w) for x,y,z,h,w in brow],
                       "3e4451",16,across=Z)
        for ii, ring in enumerate(rings):
            for j in ring:
                local = f.frame.inverted() @ f.points[j]
                q = (local.z-brow[ii][2])/brow[ii][3]
                c, sh, uv, mat = f.paint[j]
                color = mix("242538","6f7580",smooth((q+.39)*.84))
                f.paint[j] = color, sh, uv, mat
        for i in range(26):
            t = rng.uniform(-.015,.026)
            x = rng.uniform(.066,.145)
            y = .245-.59*(x-.066)
            start = (s*x, y, .097+.56*(x-.066)+t)
            end = (s*(.167+rng.random()*.059),.086+.043*rng.random(),.151+t+.026*rng.random())
            lock(f,start,end,(s*.54,.64,.59),.014,.011,
                 mix("242531","3d4353",t*25+.4),mix("51555f","b9b29f",t*20+.4),kink=.18*s)
        for i in range(21):
            t = rng.uniform(-.033,.006)
            outer = rng.uniform(.196,.235)
            lock(f,(s*.108,.224,.029+t),(s*outer,.124,.067+t),
                 (s*.61,.77,.1),.012,.013,"292939",mix("d1c9b0","515366",.78+t*15),kink=-.34*s)
        f.bind("Ear."+side, FUR)
        rim = [(-.09,-.128),(-.102,-.043),(-.073,.07),(-.011,.169),(.013,.192),
               (.029,.177),(.058,.096),(.089,.026),(.092,-.041),(.067,-.09),(.025,-.126)]
        ear(f, (s*.164,-.011,.199), (s*.52,.862,.14), [(s*a,b) for a,b in rim],
            "36394b","97877f","241a27",True)
        for i in range(9):
            u = rng.uniform(-.056,.054)
            lock(f, (s*(.168+u),.009,.122), (s*(.148+u*.36),.005,.177+rng.random()*.12),
                 (s*.42,1,0), .017, .011,"6b5c5b","c9c2a8")
    f.bind("Head", FUR)
    for i in range(23):
        x = rng.uniform(-.13,.13)
        p = Vector((x,.116,.174-3*x*x))
        lock(f,p,(x*1.33,-.092,.27-3*x*x+rng.uniform(-.02,.04)),
             (x*5,.43,1),.027,.023,"363a4a","515c70")
    # Fold the nose skin up into a snarl.
    for j in range(3):
        y = .255+.029*j
        z = .097-.009*j
        row = [(u*.098,y-.018*u*u,z-.071*u*u) for u in [(k-5)*.2 for k in range(11)]]
        f.tube(row,[.002,.01,.012,.014,.014,.014,.014,.014,.013,.008,.002],"787978",9)
    nose(f, False)
    # A healed diagonal scar, confined to one eye ridge.
    for a,b,c in [((.055,.128,.199),(.098,.203,.165),(.127,.224,.117)),
                  ((.158,.204,.059),(.183,.157,.013),(.206,.118,-.02))]:
        f.tube(path(a,b,c,6),[.001,.003,.004,.004,.003,.002,.001],"a16e64",7,kind=SKIN)


def nose(f, rat):
    f.bind("Head", WET)
    center = Vector((0,.331,-.066) if rat else (0,.457,-.029))
    scale = .54 if rat else 1.
    color = "cd8073" if rat else "231e28"
    shade = "954746" if rat else "100e16"
    rows = [(-.055,.016,.027),(-.046,.034,.039),(-.025,.067,.046),(-.008,.08,.049),
            (.013,.084,.05),(.033,.073,.042),(.046,.054,.03),(.05,.037,.021)]
    rings = []
    for z, width, reach in curve(rows, 5):
        row = []
        for i in range(70):
            a = tau*i/70
            x = sin(a)*width
            h = z + abs(x)*.13
            y = cos(a)*reach
            c = color
            if y > 0:
                # A hollow nostril in each lobe, a rolled edge and a narrow cleft.
                u, v = (abs(x)-.046)/.023, (h+.004-.34*(abs(x)-.046))/.012
                r = (u*u+v*v)**.5
                outer = smooth((1.76-r)*1.6)
                inner = smooth((1.23-r)*1.96)
                cleft = smooth((.006-abs(x))/.006)*smooth((.01-z)*53.)
                y += .009*outer - .023*inner - .006*cleft
                c = mix(c,shade,max(inner,.6*cleft))
                c = mix(c,"100e14",inner*(.55 if rat else .94))
            row.append(f.v(center+Vector((x,y,h))*scale,c,.92+z*2.7))
        rings.append(row)
    f.bands(rings)


def rat_mask(f, rng):
    def markings(p,u,h):
        light = smooth((-h + .06*sin(p.y*50))*1.35)
        c = mix("4a3030", "956348", smooth(p.y*4+.16*sin(h*6)))
        return mix(c,"e0bc8d",light)
    coat(f, RAT_HEAD, markings, lambda *_: "Head", 30, 3)
    for s,side in SIDES:
        f.bind("Head", FUR)
        for i in range(19):
            u = rng.uniform(-.079,.054)
            p = Vector((s*.101,.152,u))
            lock(f, p, (s*rng.uniform(.161,.207),rng.uniform(-.067,.052),u*1.35-.038),
                 (s,.8,u),.025,.012,mix("a78160","674336",u*7+.5),mix("f2ce9b","975f47",u*7+.5))
        f.oval((s*.056,.247,-.058),(.051,.082,.054),"ca9c74",14,9,rx(-21))
        f.tube([(s*.012,.334,-.103), (s*.059,.314,-.099), (s*.098,.247,-.085), (s*.108,.17,-.07)],
               [.009,.014,.013,.007], "703a37")
        # Forward-set eyes with a dark rim and a second ridge of short hairs.
        n = Vector((s*.72,.70,.2))
        c = Vector((s*.114,.164,.042))
        eye(f,c,n,.046,.039,s*.009,"ff592a","240f1c","593635",.25,.95)
        for _ in range(15):
            h = rng.uniform(-.013,.002)
            lock(f,(s*.079,.192,.086+h),(s*rng.uniform(.158,.176),.095,.121+h),
                 (s*.6,.73,.52),.013,.008,"492826","8b543e",kink=rng.uniform(-.66,.35))
        if s>0:
            f.bind("Whiskers", FUR)
        for i in range(14):
            z = rng.uniform(-.075,-.021)
            p = Vector((s*rng.uniform(.071,.083),rng.uniform(.253,.296),z))
            end = Vector((s*rng.uniform(.207,.346),rng.uniform(.086,.346),rng.uniform(-.189,.085)))
            mid = p.lerp(end,.56)+Vector((0,.045,.033))
            f.spike(p,mid,end,.00165,"ebc78e" if i%3 else "3b2022",n=5,sides=4)
        f.bind("Ear."+side, SKIN)
        rim = [(-.112,-.084),(-.126,-.03),(-.122,.046),(-.098,.091),(-.052,.124),(.02,.137),
               (.079,.118),(.112,.084),(.12,.039),(.108,.001),(.076,-.049),(.036,-.104),(-.045,-.112)]
        if s == -1:
            rim[7:7] = [(.094,.106),(.063,.069),(.103,.097)]
        ear(f, (s*.172,-.009,.129),(s*.48,.86,.325),[(s*a,b) for a,b in rim],
            "985044","db8474","6c3234",ring=(11,.028) if s==1 else None)
        for i in range(3):
            start = Vector((s*(.164+i*.007),.021,.067))
            tip = start+Vector((s*(.071-i*.054),-.042,.117+i*.02))
            f.spike(start,start.lerp(tip,.5)+Y*.019,tip,.0047,"ac5147",n=6)
    nose(f, True)


def jaws(f,rat):
    f.bind("Head", WET)
    length = .303 if rat else .429
    width = .08 if rat else .109
    # The upper and lower palate overlap at the hinge even at full extension.
    back = .117 if rat else .163
    f.oval((0,back,-.088),(width,.08,.063),"340e1c")
    f.oval((0,(length+back)/2,-.088),(width,(length-back)*.62,.028),"561b28",16,7)
    for lower in [False, True]:
        f.bind("Jaw" if lower else "Head", WET)
        z = -.144 if lower else -.089
        direction = 1 if lower else -1
        if lower:
            end = length-.028
            rows = [(back-.067,z+.03,.043,.039), (back,z,.101 if not rat else .073,.053),
                    (end-.093,z-.022,width*.74,.043), (end-.029,z-.021,width*.59,.033),
                    (end,z-.012,width*.31,.023)]
            coat(f, rows, lambda p,u,h: mix("bd9e82" if rat else "bcb7a5","43252d",smooth((h+.26)*2)),
                 lambda *_: "Jaw", 18,2)
            f.oval((0,(back+end)*.5,z+.01),(width*.69,(end-back)*.52,.029),"7a3133",12,8)
            f.oval((0,end-.087,z+.022),(width*.45,.072,.022),"b94952",12,6,rx(-8))
        for s,_ in SIDES:
            # Fangs at the corners, not through the opposing incisors.
            if rat:
                x = .018*s
                start = Vector((x,.267 if lower else .298,z))
                middle = start + Vector((s*.001,.034,direction*.049))
                tip = start + Vector((s*.002,.016 if lower else .028,direction*(.082 if lower else .115)))
                f.tube(path(start,middle,tip,6),[(.017,.016)]*5+[(.016,.011),(.014,.007)],
                       ["a15e33","d79046","de9e56","e4ae61","e8ba79","f6d69a","ffdead"],8,kind=BONE)
                continue
            line = [(s*.077,.196,z+.02),(s*.092,.286,z+.016),
                    (s*.073,.362,z+.003),(s*.04,.407,z), (0,.421,z)]
            if lower:
                line = [(x*.83,y-.027,h) for x,y,h in line]
            f.tube(list(curve(line,3)),.018,"762632",11)
            if s > 0:
                f.oval(line[-1],(.048,.019,.018),"762632",16,7)
            for i in range(6):
                t = i/6
                p = Vector((s*.087*(.89 if lower else 1),.219+t*.129-.012*lower,z+.018))
                length_tooth = .037 + (.018 if i%2 else 0)
                f.spike(p,p+Vector((s*.002,.003,direction*.028)),
                        p+Vector((-s*.005,-.009,direction*length_tooth)),
                        .014, ["a66945","e1ba80","ffedd0"],5,7,BONE)
            a = Vector(line[2])
            if lower:
                a.y += .011
            f.spike(a,a+Vector((s*.015,.02,direction*.061)),
                    a+Vector((s*.006,-.013,direction*(.086 if lower else .107))),
                    .024, ["a06643","e3bc84","ffe9bd","ffefd5"],8,11,BONE)
            for i in range(3):
                x = s*(.009+.016*i)
                a = Vector((x,.419-.004*i-.03*lower,z))
                a.y += .012 if lower else .002
                f.spike(a-Z*(direction*.005),a+Z*direction*.021,a+Z*direction*.042-Y*.006,.012,
                        ["bf8a53","ffedc1"],4,6,BONE)
