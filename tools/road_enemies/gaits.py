"""Four-beat walk, diagonal trot and pounce for the wolf, asymmetric bounds for the rat."""

from functools import partial
from math import cos, sin, tau

from beasts import LEGS, RAT_TAIL, WOLF_TAIL
from motion import Pose, pulse, rx, ry, rz, sample, step, turn
from sculpt import SIDES, Vector, Y, Z, smooth

# Advance, lift, body pitch, neck, head, gape.
# Keep the paws planted while the spine compresses. Offset lift and touchdown between feet.
WOLF_BITE = [
    (0, 0,0,0,0,0, 8),
    (6, -.14,-.095,-6,-10, 4,21),
    (10,-.19,-.177,-8,-18,14,32),
    (13,.024,-.042, 3,-7,11,39),
    (16,.29,.042,3,-12,-6,32),
    (17,.352,.01,2,-17,-8,3),
    (20,.38,-.095,-5,-25,3,7),
    (24,.242,-.118,-4,-19,7,10),
    (31,-.043,.038,0,1,1,15),
    (37,-.049,-.04,1,0,1,11),
    (43,0,0,0,0,0,8),
]
RAT_BITE = [
    (0, 0,0,0,0,0,8),
    (4,-.062,-.048,-4,-9,16,16),
    (7,-.105,-.067,-3,-9,25,24),
    (10,.14,.08,18,3,2,43),
    (12,.297,.21,16,6,-6,40),
    (13,.357,.22,14,2,-2,7),
    (16,.369,.113,-4,-5,9,10),
    (19,.285,-.058,-5,-5,3,14),
    (23,.046,.026,1,-1,6,12),
    (26,-.026,-.036,0,0,4,10),
    (31,0,0,0,0,0,8),
]


# Follow-up. The wolf braces its rear legs, swings from the right and
# snaps low. The rat rears up, darts in and catches the leading ankle.
WOLF_SNAP = [
    (0,0,0,0,0,0,8),
    (4,-.127,-.043, 0,7,2,9),
    (8,-.165,-.107,-3,-9,4,23),
    (11,.048,-.124,-8,-14,14,39),
    (13,.249,-.137,-10,-14,6,33),
    (14,.304,-.151,-9,-16,3,7),
    (17,.204,-.173,-7,-13,4,3),
    (21,.124,-.124,-5,-11,11,7),
    (26,-.036,-.077,-1,6,1,16),
    (30,-.024,-.019,1,4,2,7),
    (35,0,0,0,0,0,8),
]
RAT_NIP = [
    (0,0,0,0,0,0,8),
    (5,-.108,-.038, 14,12,-16,13),
    (8,-.144,-.061, 23,18,-22,27),
    (11,-.069,-.041, 9,7,-5,37),
    (14,.206,-.024, -2,-3,9,38),
    (15,.302,-.048,-4,-1,3,29),
    (16,.373,-.058,-5,-1,4,4),
    (18,.398,-.061,-4,1,4,1),
    (23,.35,-.055,-6,9,8,7),
    (28,.14,-.028,3,2,-3,12),
    (32,-.082,.011,4,1,3,17),
    (38,0,0,0,0,0,8),
]


def chase_step(rat, rear, sign, frame, point):
    """Short steps with a distinct lead paw, while the other feet support the turn."""
    if rat:
        start, land = (10, 17) if rear else (3, 16)
        lift, reset, finish = (.087, 25, 32) if rear else (.292, 23, 31)
        gain = .387 if rear else .326
        r = frame - sign * (.89 if rear else -1.11)
    else:
        start, land = (8, 16) if rear else (5, 14)
        lift, reset, finish = (.112, 19, 26) if rear else (.287, 22, 32)
        gain = .123 if rear else .41
        r = frame - sign * (1.33 if rear else -1.82)
        if not rear and sign < 0:
            lift *= .59
            gain *= .76
    drive = pulse(r,start,(start+land)*.5,land)
    back = pulse(r,reset,(reset+finish)*.5,finish)
    shift = smooth((r-start)/(land-start))*smooth((finish-r)/(finish-reset))
    point.y += gain*shift
    point.z += lift*drive + (.07 if rat else .084)*back
    point.x += sign*(.029 if rat else .083)*shift
    return (-26 if rear else -14)*drive-13*back, (-17 if rear else 24)*drive


def actions(rat):
    length = 11
    strikes = RAT_BITE if rat else WOLF_BITE
    clips = {
        "Idle-loop": (72 if rat else 102, partial(pose, rat, "idle")),
        "Run-loop": (length, partial(pose, rat, "run")),
        "Attack": (strikes[-1][0], partial(pose, rat, "attack")),
        "Alternate": (38 if rat else 35, partial(pose, rat, "alternate")),
        "Fall": (23 if rat else 29, partial(fall, rat)),
    }
    if not rat:
        clips["Sleep-loop"] = (108, sleep)
        clips["Walk-loop"] = (30, partial(pose, False, "walk"))
        clips["Pounce"] = (strikes[-1][0]+7, partial(pose, False, "pounce"))
    return clips, {"Attack": 13 if rat else 17, "Alternate": 16 if rat else 14}


def sleep(s, frame, total):
    """Rest the chin between extended forepaws. Hocks fold beside the belly."""
    p = Pose(s)
    t = frame / total
    breath = sin(tau*t)
    # Plant the paws, not the tips of the long belly and tail fur.
    p.place("Hips", (0, -.475, .355), turn(3, 1))
    p.bend("Spine", turn(-6, 1.7*breath))
    p.bend("Chest", turn(-2, -.8*breath))
    p.bend("Neck", turn(-10, -58-3.1*breath))
    p.bend("Head", turn(7, 52+2.2*breath, -4))
    for sign, side in SIDES:
        twitch = pulse(t, .66, .72, .79) if sign > 0 else 0
        p.bend("Ear."+side, turn(15*sign, 22-18*twitch, sign*21))
        for rear in (False, True):
            names = [name+"."+side for name in LEGS[rear]]
            if rear:
                target = Vector((sign*.285, -.285+.04*sign, .084))
                pastern = rx(55)
            else:
                target = Vector((sign*.203-.076, .91+.04*sign, .079))
                pastern = rx(53)
            wrist = target - pastern.to_3x3() @ (s.joints[names[3]] - s.joints[names[2]])
            p.solve(names[:3], wrist, (sign*.53, 1 if rear else -1, -.62))
            p.place(names[2], p.pos(names[2]), pastern)
            p.place(names[3], p.pos(names[3]), turn(sign*(12 if rear else 4)))
    # Curl the brush around the right flank with the feathering on the ground.
    for i, angle in enumerate((16, 25, 30, 32, 24, 21, 12)):
        name = "Tail%d"%i
        p.bend(name, rz(angle + .6*sin(tau*t-i*.4)))
        at = p.pos(name)
        at.z = (.36, .26, .184, .142, .135, .111, .077)[i]
        p.place(name, at, p.frame(name).to_3x3().to_4x4())
    return p


def pose(rat, action, s, frame, total):
    p = Pose(s)
    t = frame/total
    phase = tau*t
    walk = action == "walk"
    run = action == "run"
    second = action == "alternate"
    pounce = action == "pounce"
    if pounce:
        # Stretch only the takeoff-to-contact interval. The unmodified bite
        # and landing still line up with the muzzle hit test on frame 24.
        if frame > 10:
            frame = 10 + (frame-10)*.5 if frame < 24 else frame-7
        t = frame/(total-7)
        phase = tau*t
    strike = action == "attack" or second or pounce
    shift = Vector()
    swing = tilt = yaw = 0.
    if walk:
        # The pelvis follows the supporting hind leg while the shoulders
        # counter-rotate. Let the head scan independently of the footfalls.
        shift.z = -.019 - .017*cos(2*phase-.21)
        shift.x = .036*sin(phase-.4)
        swing = 4.7*sin(phase+.25)
        tilt = 1.8*sin(2*phase-.7)
        neck = -14 + 3.9*cos(2*phase+.3)
        nod = 3.2 - 2.5*cos(2*phase-.2)
        yaw = 5.3*sin(phase-.47)
        gape = 5 + 2.4*sin(phase*2)
    elif run:
        # Distances match the scene speeds. Alternate diagonals in the trot.
        shift.z = .001 - .026*sin(phase-.9) if rat else -.029-.031*cos(phase*2-2.31)
        shift.x = (.008 if rat else .025) * sin(phase+.83)
        swing = (5 if rat else 3.1)*sin(phase)
        tilt = 6.9*cos(phase-.6) if rat else 2.3*sin(phase*2)
        neck = -11-tilt*.73
        nod = 8-tilt*.39
        gape = 13+1.6*sin(phase*2)
    elif second:
        keys = RAT_NIP if rat else WOLF_SNAP
        shift.y, shift.z, tilt, neck, nod, gape = sample(keys,frame)
        coil = pulse(frame,0,8,15)
        tug = pulse(frame,15,20,30)
        shift.x = (-.056 if rat else .122) * (coil-.54*tug)
        swing = (-11 if rat else 17)*coil + (9 if rat else -12)*tug
        yaw = (-12 if rat else 36)*coil + (16 if rat else -22)*tug
    elif strike:
        keys = RAT_BITE if rat else WOLF_BITE
        shift.y, shift.z, tilt, neck, nod, gape = sample(keys,frame)
        if pounce:
            # The collision body travels in Godot. This arc stays on the
            # rig, with the teeth back on the bite line at contact.
            shift.z += .48*pulse(frame, 9, 13.5, 18)
            tilt += 9*pulse(frame, 8, 11, 14) - 6*pulse(frame, 13, 15, 17)
        swing = 3*sin(phase)
        yaw = -5*pulse(t,0,.25,.4) + 10*pulse(t,.4,.52,.73)
    else:
        sniff = sin(phase*5)*pulse(t,.31,.48,.86) if rat else pulse(t,.30,.49,.79)
        shift.z = (.009 if rat else .012)*sin(phase*2)
        shift.x = .012*sin(phase)
        tilt = 1.4*sin(phase*2-.5)
        swing = 1.2*sin(phase)
        neck = 2.5*sin(phase*2+.6) + (4 if rat else -26)*sniff
        nod = -tilt*.8 + 1.9*sin(phase*3) - sniff*(2 if rat else 13 + 3.5*sin(phase*9))
        yaw = 17*pulse(t,.03,.19,.35) - 13*pulse(t,.46,.74,.98)
        gape = 8 + (2.1 if rat else 4.3)*sin(phase*(5 if rat else 4))
    p.place("Hips", s.joints["Hips"]+shift, turn(swing,tilt*.38))
    p.bend("Spine",turn(-1.25*swing,tilt*.38, -swing*.33))
    p.bend("Chest",turn(-.63*swing,tilt*.24, .26*swing))
    p.bend("Neck",turn(.39*yaw + swing*.6,neck))
    bank = (-11 if rat else 32)*pulse(frame,6,14,23) if second else 0.
    p.bend("Head",turn(.61*yaw, nod, -yaw*.22+bank))
    p.bend("Jaw",rx(-gape))
    for sign, side in SIDES:
        fidget = 0.
        if action == "idle":
            fidget = pulse(t,.06,.093,.149) if sign>0 else pulse(t,.68,.73,.81)
        ear_angle = -21*pulse(t,.04,.37,.75) if strike else 0.
        p.bend("Ear."+side,turn(sign*(4+22*fidget),ear_angle+19*fidget+4*sin(phase*2+sign),sign*fidget*21))
        for rear in [False, True]:
            names = [name+"."+side for name in LEGS[rear]]
            ground = s.joints[names[-1]].copy()
            ground.z -= (.002 if rear else -.0012) if rat else (.010 if rear else .006)
            pitch = flex = 0.
            if walk:
                # The hind paw lands shortly before the forepaw on its side.
                cycle = t + (.5 if sign > 0 else 0) + (.21 if rear else 0)
                reach, lift, progress = step(cycle, 1.25, .61, .095 if rear else .11)
                ground.y += reach
                ground.z += lift
                flex = 38 * reach
                if not rear:
                    p.bend(names[0],rx(0),(sign*.006,.21*reach,.002))
                pitch = -23*pulse(progress,.06,.33,.68) + 8*pulse(progress,.47,.76,.98)
            elif run:
                cycle = t + (.48*rear + (.115 if sign>0 else 0) if rat else (.5*rear + (.5 if sign>0 else 0)))
                stride = (2.85 if rat else 5.8) * total/30.
                stride_y, lift, progress = step(cycle, stride, .34 if rat else .387, .076 if rat else .166)
                ground.y += stride_y
                ground.z += lift
                flex = (62 if rat else 98)*stride_y/stride
                # The blade glides along the ribcage to extend the forelimb
                # without popping the elbow straight before a footfall.
                reach = (.28 if rat else .193)*stride_y
                if not rear:
                    p.bend(names[0],rx(0),(sign*.009,reach,.004))
                elif rat:
                    p.bend(names[0],rx(0),(sign*.029,.27*reach,.006))
                pitch = -25*pulse(progress,.14,.36,.7) + 9*pulse(progress,.53,.80,.99)
            elif second:
                pitch, flex = chase_step(rat, rear, sign, frame, ground)
            elif strike:
                r = frame+sign*.57
                if rat:
                    start = 7.3 if rear else 6.5
                    finish = 19 if rear else 18
                    reset, stop = 19, 26
                    leap = pulse(r,start,13,finish)
                    ground.z += (.165 if rear else .413)*leap + .089*pulse(r,reset,22,stop)
                    distance = .282 if rear else .416
                else:
                    start = 11 if rear else 9.5
                    finish = 22 if rear else 21
                    reset, stop = 24, 34
                    leap = pulse(r,start,17 if rear else 15.5,finish)
                    ground.z += (.164 if rear else .27)*leap + .143*pulse(r,reset,29,stop)
                    distance = .201 if rear else .42
                advance = smooth((r-start-.5)/(finish-start-2.7))
                recover = smooth((r-reset-.72)/(stop-reset-1.6))
                ground.y += distance*(advance-recover)
                if pounce:
                    flight = pulse(r, 10 if rear else 8.5, 14, 20 if rear else 18)
                    ground.z += (.53 if rear else .48)*flight
                    ground.y += (-.24 if rear else .38)*flight
                pitch = (-41 if rear else -17)*leap
                flex = (-21 if rear else 16)*leap
            pastern = rx(flex)
            wrist = ground - pastern.to_3x3() @ (s.joints[names[3]] - s.joints[names[2]])
            p.solve(names[:3],wrist,(sign*(.57 if rat else .37), 1 if rear else -1, .05))
            p.place(names[2],p.pos(names[2]),pastern)
            p.place(names[3],p.pos(names[3]),turn(sign*4,pitch))
    for i in range(len(RAT_TAIL if rat else WOLF_TAIL)-1):
        a = phase-i*.43
        wag = (3.4 if rat else 5.2)*sin(a)
        # Keep the trailing tip close to ground level as the body bounds.
        if rat:
            base = s.joints["Tail%d"%i]
            fade = max(0.,1-i*.315)
            root = base + Vector((shift.x*fade,shift.y,shift.z*fade))
            root.x += .093*sin(a)*min(1,i*.18)
            root.z += .19*max(0,shift.z)*min(1,i*.25)
            if second:
                root.z += .23*pulse(frame,0,8+i*.51,28)*min(1,i*.15)
            p.place("Tail%d"%i,root,rz(wag*2))
        else:
            if second:
                wag += 4.7*sin(a+.7)*pulse(t,0,.24,.89)
            counter = (tilt * .38 + max(0.,-shift.z) * 55) if i == 0 else 0
            p.bend("Tail%d"%i,turn(wag, -counter + 2.8*sin(a+.5) - (2.5 if run else 0)))
    return p


def fall(rat, s, frame, total):
    p = Pose(s)
    t = frame/total
    drop = smooth(t*1.52)
    roll = (92 if rat else 87)*drop + 6 * pulse(t,.53,.69,.89)
    hip = s.joints["Hips"].copy()
    hip.z += (.235 if rat else .297)*drop - drop*hip.z + .052*pulse(t,.6,.77,.94)
    hip.x += (.16 if rat else .405) * smooth(t*1.39)
    hip.y -= .21 * drop
    p.place("Hips",hip,ry(roll))
    if not rat:
        p.bend("Spine",rz(5.8*drop))
        p.bend("Tail0",rz(7.7*drop))
        p.bend("Tail4",rz(10*drop))
    else:
        p.bend("Whiskers",ry(67*drop) @ rz(-32*drop))
    p.bend("Chest", rz(-3*drop))
    p.bend("Neck",turn((-13 if rat else 25)*drop,9*sin(t*3.14)))
    p.bend("Head",turn(6*drop, -9*drop, 3*drop))
    p.bend("Jaw",rx(-8 - 21*pulse(t,0,.36,.78)))
    for sign, side in SIDES:
        for i in range(2):
            h = 1 if i else -1
            a = (24*h+12*sign)*drop + 18*sin(t*9)*pulse(t,0,.3,.86)
            for name, angle in zip(LEGS[i], (a, -a*1.51, a*.72, 0)):
                fold = 0
                if name in ("Arm","Thigh"):
                    fold = ((-6 if rat else -10) if sign==1 else (-48 if rat else -37))*drop
                    if i and sign>0 and not rat:
                        fold -= 3*drop
                p.bend(name+"."+side,ry(fold) @ rx(angle))
        p.bend("Ear."+side,ry(-sign*53*drop))
    if rat:
        for i in range(len(RAT_TAIL)-1):
            joint = s.joints["Tail%d"%i]
            end = Vector((joint.x - .14, joint.y - .18, max(.035, joint.z*.49)))
            end.z -= smooth((i-2)/6)*.054
            p.place("Tail%d"%i, joint.lerp(end,drop),rz(7*sin(t*9-i*.34)*drop))
    return p
