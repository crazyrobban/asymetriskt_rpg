"""Two different four-legged anatomies sharing contact and gait helpers."""

from math import cos, sin, tau
from random import Random

from motion import Skeleton, rx, ry, rz
from pelt import blend, curve, lock, trunk
from sculpt import BONE, FUR, SKIN, SIDES, TAIL, WET, Vector, X, Y, Z, mix, path, smooth

# The foreleg has a short pastern. In the hindleg the corresponding joint
# is the raised hock. Each chain ends at a separate mobile paw.
WOLF_FORE = [(.204, .39, .882), (.237, .216, .524), (.215, .418, .184), (.192, .454, .082)]
WOLF_HIND = [(.165, -.496, .869), (.201, -.228, .547), (.211, -.612, .274), (.172, -.558, .086)]
RAT_FORE = [(.162, .204, .341), (.198, .091, .203), (.195, .245, .075), (.167, .292, .037)]
RAT_HIND = [(.153, -.309, .363), (.189, -.101, .212), (.184, -.376, .09), (.154, -.261, .048)]

LEGS = (("Arm", "Forearm", "Wrist", "Paw"), ("Thigh", "Shin", "Hock", "Foot"))
WOLF_TAIL = [
    (0, -.68, .90), (.015, -.82, .844), (.034, -.963, .693), (.052, -1.088, .515),
    (.066, -1.249, .393), (.071, -1.407, .349), (.055, -1.549, .355), (.018, -1.68, .392),
]
RAT_TAIL = [
    (0, -.475, .312), (.02, -.58, .25), (.051, -.68, .134), (.105, -.78, .066),
    (.184, -.866, .044), (.24, -.972, .039), (.234, -1.101, .034), (.178, -1.213, .031),
    (.09, -1.309, .027), (-.018, -1.395, .026), (-.118, -1.483, .032),
    (-.155, -1.582, .056), (-.148, -1.696, .086), (-.095, -1.77, .119),
]


def motion(actor):
    import gaits
    rat = actor == "giant_rat"
    s = Skeleton()
    hips, spine, chest, neck, head = [
        (0, -.301, .37), (0, -.104, .399), (0, .118, .342), (0, .223, .34), (0, .316, .365)
    ] if rat else [
        (0, -.475, .856), (0, -.11, .863), (0, .216, .886), (0, .386, .956), (0, .68, 1.14)
    ]
    s.add("Hips", hips, spine)
    s.add("Spine", spine, chest, "Hips")
    s.add("Chest", chest, neck, "Spine")
    s.add("Neck", neck, head, "Chest")
    snout = Vector(head) + Vector((0, .334, -.078) if rat else (0, .479, -.046))
    s.add("Head", head, snout, "Neck")
    if rat:
        s.add("Whiskers",Vector(head)+Vector((.073,.251,-.054)),snout+X*.213,"Head")
    s.add("Jaw", Vector(head) + Vector((0, .075, -.053) if rat else (0, .104, -.069)),
          snout - Z*(.062 if rat else .115), "Head")
    for sign, side in SIDES:
        ear = Vector(head) + Vector((sign*.115, .008, .103) if rat else (sign*.123, .004, .154))
        s.add("Ear."+side, ear, ear+Z*(.136 if rat else .21), "Head")
        for rear, chain in enumerate((RAT_FORE, RAT_HIND) if rat else (WOLF_FORE, WOLF_HIND)):
            joints = [Vector((sign*x, y, z)) for x,y,z in chain]
            joints.append(joints[-1] + Vector((sign*.018, .106 if rat else .141, -.024)))
            parent = "Hips" if rear else "Chest"
            for i, limb in enumerate(LEGS[rear]):
                name = limb+"."+side
                s.add(name, joints[i], joints[i+1], parent)
                parent = name
    tail = RAT_TAIL if rat else WOLF_TAIL
    for i, (a, b) in enumerate(zip(tail, tail[1:])):
        s.add("Tail%d"%i, a, b, "Hips" if not i else "Tail%d"%(i-1))
    clips, contact = gaits.actions(rat)
    return s, clips, contact


def model(f, actor, rig):
    from muzzles import muzzle
    rat = actor == "giant_rat"
    rng = Random(31 if rat else 54)
    trunk(f, rat, rng)
    ruff(f, rat, rng)
    for sign, side in SIDES:
        for rear in (False, True):
            leg(f, rig, rat, rear, sign, side, rng)
    tail(f, rat, rng)
    muzzle(f, rig, rat, rng)


def ruff(f, rat, rng):
    f.bind("Neck", FUR)
    if rat:
        f.tube([(0,.17,.34), (0,.25,.354), (0,.336,.36), (0,.43,.356)],
               [(.187,.184), (.191,.166), (.176,.16), (.132,.14)],
               ["573739", "4c3435", "604437", "815642"], 22,
               weights=["Chest", {"Chest":.5,"Neck":.5}, "Neck", "Head"])
        return
    line = [(0,.224,.848), (0,.36,.929), (0,.451,1.008), (0,.574,1.081), (0,.704,1.141), (0,.799,1.167)]
    sizes = [(.239,.26), (.289,.303), (.286,.327), (.245,.257), (.19,.194), (.115,.139)]
    w = ["Chest", "Chest", {"Chest":.45,"Neck":.55}, "Neck", {"Neck":.33,"Head":.67}, "Head"]
    rings = f.tube(line, sizes, "53586a", 28, weights=w)
    # Light chin and dark dorsal ridge, blended into a silver mantle.
    back = Vector((0, -.61, .793))
    for i, ring in enumerate(rings):
        for j, index in enumerate(ring):
            root = f.points[index]
            d = (root-Vector(line[i])).normalized()
            a = back.dot(d)
            top = mix("647082", "1e2539", smooth((a-.08)*1.3))
            color = mix(top, "c4c1b1", smooth((-a+.17*sin(j*4)) * 1.54))
            _, shade, uv, tag = f.paint[index]
            f.paint[index] = color, shade, uv, tag
            if i in (0, 5):
                continue
            for k in range(3):
                size = rng.uniform(.73, 1.19) * (1 if k else .79)
                extent = (.266 if i!=4 else .21)*size
                # Angle from cheek to shoulder, hanging vertically below the chin.
                t = Vector((d.x*.29, -.98 + .53*max(0.,-a), -.83 + .94*a)).normalized()
                start = root - d*.034 + (d.cross(t))*(k-1)*.025 + t*rng.uniform(-.041,.018)
                tip = root + extent*t + d*rng.uniform(.005,.044)
                highlight = mix(color, "ced9db", rng.uniform(.09,.34))
                lock(f, start, tip, d, .035*size, .021*size, mix(color,"212535",.28),
                     highlight, w[i], rng.uniform(-.7,.7))


def leg(f, rig, rat, rear, sign, side, rng):
    names = [name+"."+side for name in LEGS[rear]]
    a,b,c,d = [rig.joints[n] for n in names]
    # Continuous elbow/knee folds. The volume at the haunch extends above the hip.
    if rat:
        sizes = [.08,.113,.104,.091,.065,.044,.036,.03,.029] if rear else [
            .059,.081,.073,.06,.044,.033,.026,.022,.021]
        paints = ["53333a","6e463e","845541","8d6048","a37459","a87463","995c58","ba7366","cb816e"]
    else:
        sizes = [.106,.182,.183,.143,.097,.083,.061,.055,.057] if rear else [
            .094,.153,.143,.118,.098,.091,.067,.059,.06]
        paints = ["333c4b","545f70","637086","53586b","8c909b","b4b1a9","c8beaf","a59d93","c3b4a1"]
    f.bind(names[0], FUR)
    p = a + Vector((-sign*sizes[0]*.37, -.026, sizes[0]*1.7))
    series = [p, a, a.lerp(b, .35), a.lerp(b, .74), b, b.lerp(c,.35), b.lerp(c,.78), c,
              c.lerp(d,.44), c.lerp(d,.87), d]
    # The taper joins into the pad without a separate cuff at the pastern.
    sizes[-1:] = [sizes[-1]*.90, sizes[-1]*1.17, sizes[-1]*1.18]
    paints[-1:] = [paints[-1]]*3
    weights = ["Hips" if rear else "Chest", names[0], names[0],
               {names[0]:.89, names[1]:.11}, {names[0]:.47, names[1]:.53},
               names[1], names[1], {names[1]:.39, names[2]:.61}, names[2], names[2], names[3]]
    f.tube(series, [(r*.83, r*(1.17 if i in (1,2) else 1)) for i,r in enumerate(sizes)],
           paints, 15, weights=weights)
    for i in [1,2,3,4,5]:
        p, r = series[i], sizes[i]
        for j in range(8):
            t = rng.uniform(-2.39, 2.67)
            normal = Vector((sign*cos(t),sin(t),.13))
            start = p + normal * (r*.71)
            tip = p + normal * r*1.04 + Vector((0, -r*.37, -r*rng.uniform(.53,1.15)))
            lock(f, start, tip, normal, r*.17, r*.11, paints[i], paints[i+1], weights[i])
    if not rat:
        # Guard hairs trail the thigh, with a much shorter forelock past the wrist.
        for i in [1, 2, 3, 5]:
            p, r = series[i], sizes[i]
            direction = (series[i+1]-series[i]).normalized()
            u = direction.cross(X)
            for k in range(9):
                angle = (k-4)*.32 + rng.uniform(-.1,.1)
                n = (sign*cos(angle)*X + sin(angle)*u).normalized()
                start = p + n*r*.69
                tip = p + n*r*.94 + direction*r*rng.uniform(.49,.95) - Y*r*.22
                lock(f,start,tip,n,.014,r*.094,paints[i],mix(paints[i+1],"a9adae",.21),weights[i])
    f.bind(names[3], SKIN if rat else FUR)
    if rat:
        hand(f, d, rear, sign)
    else:
        paw(f, d, sign)


def paw(f, p, sign):
    f.oval(p + Vector((0,.027,-.006)), (.084,.102,.069), "8d8073")
    for i in range(4):
        x = i - 1.5
        a = p + Vector((x*.043, .115 - .026*(abs(x)-.5), -.034))
        f.oval(a, (.031,.057,.04), "c9b595" if abs(x)<1 else "b09c88", 10, 6, rz(-x*7))
        f.spike(a+Y*.037, a+Y*.069, a+Vector((.008*x,.08,-.03)), .014,
                ["51433f","221e24","15131b"], n=4, sides=7, kind=BONE)
    f.oval(p + Vector((sign*.008,-.022,-.045)), (.061,.047,.03), "29232a", 10, 6, kind=WET)


def hand(f, p, rear, sign):
    f.oval(p+Vector((0,.022,-.007)), (.051,.057,.026), "bd7465")
    for i in range(5 if rear else 4):
        x = i - (2 if rear else 1.5)
        root = p + Vector((x*.018,.034,-.012))
        knuckle = p + Vector((x*.025,.077 - x*x*.005,-.022))
        nail = p + Vector((x*.033,.116 - x*x*.01,.011-p.z))
        f.tube([root, knuckle, knuckle.lerp(nail,.33), nail], [.013,.012,.014,.009],
               ["a85d55","d28b72","efa187","9e5748"], 8)
        f.spike(nail, nail+Vector((x*.006,.022,.006)), nail+Vector((x*.009,.032,-.006)),
                .008, ["9b6653","f7dcaa"], n=3, sides=6, kind=BONE)


def tail(f, rat, rng):
    points = RAT_TAIL if rat else WOLF_TAIL
    count = len(points)-1
    f.bind("Tail0", TAIL if rat else FUR)
    line, sizes, weights, colors = [], [], [], []
    for i, p in enumerate(curve(points, 9 if rat else 3)):
        u = i/(9 if rat else 3)
        t = u/count
        line.append(p)
        weights.append(blend([(j+.5,"Tail%d"%j) for j in range(count)], u))
        if rat:
            k = i % 3
            sizes.append((.045*(1-t)**1.17+.007) * (.93 if k==0 else 1))
            colors.append(mix("864147" if k==0 else "ba6860", "e6a18b", t*.74))
        else:
            width = (.079 + .057*sin(t*3.84)) * (1-smooth((t-.75)*4)*.91)
            sizes.append((width*.8, width))
            colors.append(mix(mix("34394b","687080",smooth(t*1.9)), "c7c7bc", smooth((t-.78)*5.5)))
    f.tube(line, sizes, colors, 12 if rat else 17, weights=weights)
    if rat:
        return
    for i in range(2,len(line)-1):
        p = Vector(line[i])
        tangent = (Vector(line[i+1])-Vector(line[i-1])).normalized()
        for j in range(8):
            a = (j+rng.random()) * tau/8
            n = X*cos(a) + tangent.cross(X)*sin(a)
            r = sizes[i][1]
            tip = p + n*r*1.14 + tangent*rng.uniform(.144,.262)
            lock(f, p+n*r*.59, tip, n, .023, .013, colors[i],
                 mix(colors[i+1], "d5d3c8", rng.uniform(.01,.29)), weights[i])
