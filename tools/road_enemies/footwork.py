"""Plant the feet, pass the weight through the trunk, then lead with the weapon."""

from functools import partial
from math import cos, radians, sin, tau

from followups import keys
from motion import Pose, pulse, rx, ry, rz, sample, step, turn
from outlaws import LENGTH, REST, STRING
from sculpt import SIDES, Matrix, Vector, X, Y, Z, clamp, smooth


# Pelvis (offset from rest), chest and head (world angles), jaw opening.
# Keys at 17, 21 and 32 correspond to impact or release in Godot.
CROUCH = (0,0,-.055, 13,-11,3, -6,-3,-5, 6)
GUARD = (0,0,-.065, 26,-9,4, -5,-5,-3, 0)
READY = (0,0,-.044, 15,-6,-2, -4,-4,-1, 0)
TORSO = {
    "goblin":[
        (0,*CROUCH),
        (5,.042,-.067,-.104, 35,-14,8, -8,0,-9, 14),
        (10,.078,-.127,-.157, 59,-16,11, -7,4,-12, 21),
        (13,.085,-.037,-.102, 43,-6,9, -5,-3,-8, 24),
        (16,.052,.12,-.056, -9,-15,-9, -4,-8,1, 17),
        (17,.024,.153,-.088, -31,-21,-13, -7,-9,5, 9),
        (21,-.052,.184,-.14, -66,-27,-14, -23,-15,11, 3),
        (26,-.072,.125,-.152, -44,-26,-5, -12,-7,7, 6),
        (33,.019,-.017,-.052, 16,-8,5, -3,1,-5, 10),
        (37,.006,-.009,-.071, 16,-13,3, -5,-3,-3, 7),
        (40,*CROUCH)],
    "bandit":[
        (0,*GUARD),
        (7,.045,-.081,-.103, 45,-5,5, -5,-3,-6, 0),
        (13,.088,-.147,-.129, 68,6,-5, 6,1,-8, 0),
        (17,.053,-.024,-.062, 46,3,-8, 3,-4,-6, 0),
        (19,.033,.081,-.044, 12,-7,-9, -4,-9,1, 0),
        (21,.019,.172,-.091, -31,-17,-5, -11,-11,4, 0),
        (25,-.061,.218,-.148, -60,-21,6, -23,-13,7, 0),
        (31,-.07,.15,-.12, -42,-16,8, -14,-5,5, 0),
        (39,-.018,.052,-.074, -4,-8,4, -4,-4,-2, 0),
        (47,.013,-.009,-.091, 28,-11,6, -6,-6,-4, 0),
        (54,*GUARD)],
    "bandit_archer":[
        (0,*READY),
        (6,.032,-.023,-.067, 22,-9,1, -3,-2,-1, 0),
        (16,-.023,.053,-.051, 43,-4,-1, 0,2,-4, 0),
        (25,-.021,.067,-.057, 64,0,-3, -1,-4,-8, 0),
        (31,-.01,.058,-.053, 65,0,-4, -1,-5,-9, 0),
        (35,.003,.026,-.058, 73,1,-1, 0,-3,-5, 0),
        (41,.026,-.031,-.072, 67,1,7, -2,-5,-2, 0),
        (49,.038,-.019,-.045, 42,0,-5, -16,-10,-9, 0),
        (57,.047,.015,-.055, 25,-3,-8, -6,-17,-6, 0),
        (64,-.002,.03,-.078, 12,-11,-5, -17,-23,-7, 0),
        (71,-.005,0,-.051, 13,-8,-2, -6,-7,-3, 0),
        (74,*READY)],
}

# World positions of each grip, then yaw, pitch and roll. The goblin slashes
# across at hip height. The human cuts diagonally down over his shield.
CLUB = (.334,.264,.668, 8,-36,38)
CLAW = (-.27,.495,.785, -13,-31,17)
STEEL = (.426,.244,1.139, 21,-23,18)
GUARD_HAND = (-.238,.557,1.207, -9,4,-8)
RIGHT = {
    "goblin":[
        (0,*CLUB), (6,.443,.026,.64, 30,-17,63),
        (11,.431,-.24,.963, 61,24,76),
        (14,.538,.065,1.014, 61,-7,55),
        (16,.35,.568,.963, 18,-69,20),
        (17,.078,.729,.882, -9,-91,-5),
        (19,-.316,.556,.747, -55,-94,-33),
        (22,-.417,.227,.612, -92,-124,-36),
        (26,-.285,.396,.579, -58,-133,-32),
        (31,.201,.446,.66, 16,-118,20),
        (35,.381,.251,.626, 16,-55,52), (40,*CLUB)],
    "bandit":[
        (0,*STEEL),(7,.442,.182,1.387, 23,16,24),
        (13,.379,-.294,1.858, 58,73,28),
        (17,.469,-.027,1.96, 46,58,28),
        (19,.42,.421,1.814, 22,4,28),
        (20,.293,.693,1.576, 12,-48,9),
        (21,.106,.851,1.272, -8,-96,-1),
        (23,-.261,.763,.966, -41,-138,-23),
        (27,-.427,.361,.83, -81,-143,-8),
        (30,-.376,.304,.84, -77,-139,1),
        (37,.013,.534,.917, -9,-114,2),
        (44,.49,.263,1.067, 28,-54,31),
        (50,.45,.203,1.12, 20,-18,24),(54,*STEEL)],
}
LEFT = {
    "goblin":[
        (0,*CLAW),(6,-.211,.543,.792, -4,-20,26),
        (11,-.086,.582,.939, 6,-10,17),
        (15,-.351,.434,.749, -41,-42,33),
        (19,-.54,-.076,.814, -111,-17,2),
        (23,-.49,-.231,.958, -139,2,-8),
        (28,-.505,.047,.789, -78,-25,-7),
        (35,-.29,.49,.821, -11,-22,35), (40,*CLAW)],
    "bandit":[
        (0,*GUARD_HAND), (8,-.143,.587,1.373, 6,11,4),
        (14,-.146,.626,1.293, -14,7,15),
        (18,-.421,.452,1.274, -47,8,12),
        (21,-.602,.09,1.248, -83,-6,-19),
        (27,-.507,-.267,1.084, -113,-22,-35),
        (33,-.547,-.014,1.12, -83,-12,-12),
        (39,-.473,.321,1.173, -41,-3,-5),
        (48,-.243,.561,1.26, -6,6,-9), (54,*GUARD_HAND)],
}
ALT_BODY, ALT_RIGHT, ALT_LEFT = keys(CROUCH, GUARD, READY, CLUB, CLAW, STEEL, GUARD_HAND)
BOW = (-.27,.42,1.119, -17,-31,-43, .176)
DRAW = [
    (0,*BOW),(6,-.312,.387,1.003, -22,-34,-39,.189),
    (13,-.184,.568,1.354, -11,-9,-24,.24),
    (17,.023,.68,1.564, -11,2,-13,.302),
    (25,.121,.742,1.469, -3,-7,-9,.658),
    (31,.123,.739,1.467, -3,-7.5,-9,.668),
    (32,.119,.755,1.47, -3,-7.5,-9,.197),
    (33,.113,.76,1.481, -2,-6,-11,.152),
    (34,.095,.739,1.476, -2,-6,-13,.183),
    (36,.013,.696,1.415, -5,-9,-15,.176),
    (43,-.265,.488,1.134, -21,-25,-35,.176),
    (50,-.347,.385,1.057, -29,-29,-51,.176),
    (59,-.309,.427,1.134, -24,-29,-55,.176),
    (66,-.222,.414,1.126, -19,-32,-53,.176),
    (74,*BOW)]


def actions(actor):
    small = actor == "goblin"
    return {
        "Idle-loop": (84 if small else 117, partial(pose,actor,"idle")),
        "Run-loop": (14 if small else 18, partial(pose,actor,"run")),
        "Attack": (TORSO[actor][-1][0], partial(pose,actor,"attack")),
        "Alternate": (ALT_BODY[actor][-1][0], partial(pose,actor,"alternate")),
        "Fall": (25 if small else 29, partial(fall,actor)),
    }, {"Attack": {"goblin":17,"bandit":21,"bandit_archer":32}[actor],
        "Alternate": {"goblin":21,"bandit":16,"bandit_archer":24}[actor]}


def torso(actor, action, frame, t):
    small = actor == "goblin"
    a = tau*t
    if action == "attack":
        return sample(TORSO[actor],frame)
    if action == "alternate":
        return sample(ALT_BODY[actor],frame)
    if action == "run":
        # Swing the ribcage against the pelvis. Keep the gaze on the target.
        stride = sin(a+.28)
        lift = cos(2*a-2.37)
        return (.026*stride, -.011, (-.067 if small else -.092)-(.033 if small else .041)*lift,
                2+15*stride, (-19 if small else -14)-2.4*lift, -4.5*sin(a),
                4*stride, -4+2.7*sin(a*2), -4*stride, 9+2.4*lift)
    x,y,z,yaw,pitch,roll,look,nod,tilt,gape = TORSO[actor][0][1:]
    breath = sin(a*2)
    shift = sin(a)
    check = pulse(t,.06,.22,.46)-pulse(t,.57,.72,.95)
    return (x+.023*shift,y+.007*breath,z+.012*breath,
            yaw+2.3*shift,pitch+2.1*sin(2*a+.25),roll-.8*shift,
            look+(23 if small else 15)*check,nod+2*sin(2*a-.52)-check*3,
            tilt+check*(6 if small else 3),gape+2.4*sin(2*a)+5*pulse(t,.47,.54,.73))


def pose(actor,action,s,frame,total):
    p = Pose(s)
    t = frame/total
    a = tau*t
    small = actor == "goblin"
    run = action == "run"
    attack = action in ("attack", "alternate")
    x,y,z,yaw,pitch,roll,look,nod,tilt,gape = torso(actor,action,frame,t)
    root_yaw = -13*sin(a+.28) if run else yaw*.46
    p.place("Hips",s.joints["Hips"] + Vector((x,y,z)),turn(root_yaw,pitch*.2,roll*.36))
    p.place("Spine",p.pos("Spine"),turn((yaw+root_yaw)*.5,pitch*.62,roll*.6))
    p.place("Chest",p.pos("Chest"),turn(yaw,pitch,roll))
    p.place("Neck",p.pos("Neck"),turn(look*.72+yaw*.28,nod*.29+pitch*.71,tilt*.6))
    p.place("Head",p.pos("Head"),turn(look,nod,tilt))
    if small:
        p.bend("Jaw",rx(-gape))
        toss = 38*pulse(t,.35,.5,.63) if attack else 0
        p.bend("Knot", turn(0,7*sin(a*2)+toss,5*sin(a*3)-tilt*.45))
        for sign, side in SIDES:
            twitch = pulse(t,.42,.48,.55) if sign>0 else pulse(t,.56,.63,.69)
            p.bend("Ear."+side,turn(sign*(4.4*sin(a*2)+.32*toss),0,
                                    sign*(5*sin(a*2+sign)-14*twitch)))
    elif not actor == "bandit_archer":
        flare = 24*pulse(t,.26,.41,.69) if attack else 0
        p.bend("Hem",turn(-yaw*.53,(-38 if run else -8)+pitch*-.55-flare + 5*sin(a*2),4*sin(a)))
    for sign,side in SIDES:
        stride(p,actor,action,frame,t,total,sign,side)
    if actor == "bandit_archer":
        archery(p,action,frame,t)
    else:
        blades(p,small,actor,action,frame,t)
    return p


def stride(p,actor,action,frame,t,total,sign,side):
    small = actor == "goblin"
    bow = actor == "bandit_archer"
    right = sign > 0
    chain = [name+"."+side for name in ("Thigh","Shin","Foot")]
    base = p.joint[chain[-1]]
    point = Vector((sign*(.169 if small else .19),-sign*(.133 if small else .176),base.z))
    yaw = 32 if right else -12
    pitch = 0.
    if action == "run":
        speed = 3.55 if small else 3.26 if bow else 3.3
        distance,lift,flight = step(t + (.5 if right else 0), speed*total/30.,
                                    .324 if small else .362,.175 if small else .245)
        point.x = sign*((.114 if small else .096)+lift*.18)
        point.y = distance - (.018 if small else .04) - lift*.46
        point.z += lift
        yaw = sign*(9 if small else 5)
        pitch = -52*pulse(flight,.01,.352,.72)+13*pulse(flight,.59,.854,.998)
    elif action == "alternate":
        if bow:
            # The right leg braces against the ground. Bend the leading
            # knee in line with the front boot as the bow cants.
            press = smooth((frame-2)/11)*smooth((41-frame)/13)
            if right:
                yaw += 24*press
            else:
                point.y += .329*press
                point.x -= .055*press
                point.z += .09*(pulse(frame,1,7,14)+pulse(frame,27,34,41))
                yaw += 13*press
        elif small:
            leap = pulse(frame, 14, 18, 21+right)
            drive = smooth((frame-12)/9)*smooth((42-frame)/10)
            spring = pulse(frame,31,37,43) if right else pulse(frame,26,29,32)
            point.z += (.22 if right else .14)*leap + (.133 if right else .088)*spring
            if not right:
                drive = smooth((frame-14)/6)*smooth((32-frame)/6)
            point.y += (.549 if right else .09)*drive
            point.x += sign*.091*drive
            pitch = -28*leap
            yaw -= (34 if right else 15)*drive
        elif right:
            drive = smooth((frame-9)/8)*smooth((36-frame)/12)
            point.y += .73*drive
            point.z += .104*(pulse(frame,8,13,18)+pulse(frame,23,30,37))
            yaw -= 39*drive
            pitch = 13*pulse(frame,10,14,17)
    elif action == "attack":
        if bow:
            stride = smooth((frame-3)/10)*smooth((69-frame)/10)
            if not right:
                point.y += .14*stride
                point.x -= .029*stride
                point.z += .074*(pulse(frame,2,8,14)+pulse(frame,58,64,70))
                yaw += 17*stride
        else:
            start, end, reset, last = (9,18,26,36) if small else (10,22,32,49)
            drive = smooth((frame-start)/(end-start))*smooth((last-frame)/(last-reset))
            if right:
                point.y += (.457 if small else .638)*drive
                point.x += .048*drive
                point.z += (.109 if small else .15)*(pulse(frame,start-1,start+4,end+1)
                                                       + pulse(frame,reset-1,reset+6,last+1))
                yaw -= 39*drive
                pitch = 17*pulse(frame,start,start+6,end)
            else:
                yaw -= 9*drive
    # Roll across heel/toe rather than rocking the boot through the road.
    rocker = (.069 if not small else .063) if pitch>0 else (.229 if not small else .191)
    point.z += rocker*abs(sin(radians(pitch))) - base.z*(1-cos(radians(pitch)))
    p.solve(chain,point,(sign*(.26 if small else .11)+sin(radians(yaw)),1,-.027))
    p.place(chain[-1],p.pos(chain[-1]),turn(yaw,pitch))


def grip(p, side, goal, rotation, pole):
    names = [name+"."+side for name in ("Arm","Forearm","Hand")]
    p.frames.pop(names[0],None)
    shoulder = p.pos(names[0])
    # Small scapula movement cushions the reach at full extension.
    delta = Vector(goal)-shoulder
    reach = sum((p.joint[b]-p.joint[a]).length for a,b in zip(names,names[1:]))
    extend = min(.068,max(0.,delta.length-reach+.019))
    p.place(names[0],shoulder+delta.normalized()*extend)
    p.solve(names,goal,pole)
    p.place(names[-1],p.pos(names[-1]),rotation)


def blades(p,small,actor,action,frame,t):
    a = tau*t
    for sign,side in SIDES:
        table = RIGHT if sign>0 else LEFT
        if action == "alternate":
            table = ALT_RIGHT if sign>0 else ALT_LEFT
        x,y,z,yaw,pitch,roll = sample(table[actor],frame if action in ("attack", "alternate") else 0)
        high = 0.
        if action == "run":
            beat = sign*sin(a+.52)
            reach = 1 if small else .79
            x = sign*((.358 if small else .389)+.033*cos(a))
            y = (.31 if small else .358)+.244*beat*reach
            z = (.701 if small else 1.134)+.096*beat+.041*sin(a*2)
            if sign>0:
                yaw += 14*beat
                pitch = (-31 if small else -17)-18*beat
                roll = (48 if small else 23)+10*cos(a)
            else:
                yaw = (-32 if small else -23)+13*beat
                pitch += beat*12
                roll -= 17*cos(a)
        elif action == "idle":
            x += .015*sin(a)
            y += .013*sin(2*a+.43+sign*.2)
            z += .023*sin(2*a-.47+sign*.2)
            yaw += 3.6*sin(a)
            pitch += 3.6*sin(2*a+.12)
        elif sign>0:
            high = pulse(t,.12,.35,.47) if action == "alternate" and small else pulse(t,.1,.305,.478)
        grip(p,side,(x,y,z),turn(yaw,pitch,roll),
             (sign*(.61+high*.62),-.76,-.77+.59*high))
    if small:
        for i in range(3):
            claw = 21*pulse(t,.26,.51,.75) if action in ("attack", "alternate") else 0.
            p.bend("Claw%d"%i,rx(-12-12*sin(a*2+i*.57)-claw))


def archery(p,action,frame,t):
    """The bow, both hand targets and the drawn arrow share one line of aim."""
    a = tau*t
    shot = action in ("attack", "alternate")
    tick = frame if shot else 0
    low = action == "alternate"
    if low:
        tick = frame * 31 / 23 if frame < 24 else frame + 8
    x,y,z,yaw,pitch,roll,draw = sample(DRAW,tick)
    if action == "run":
        x = -.18+.056*sin(a)
        y = .483+.026*sin(a*2)
        z = 1.174+.073*cos(a*2-.55)
        yaw = -21+11*sin(a-.53)
        pitch = -28+9*sin(a*2)
        roll = -53+12*sin(a+.45)
    elif not shot:
        x += .017*sin(a)
        y += .012*sin(a*2)
        z += .023*sin(a*2+.57)
        yaw += 3*sin(a)
        pitch += 2*sin(a*2)
    crouch = smooth((frame-2)/14)*smooth((35-frame)/10) if low else 0.
    z -= .319*crouch
    x += .015*crouch
    if low:
        # Pass the fletching beneath the jaw before drawing to the cheek.
        clear = pulse(frame, 7, 14, 21)
        z -= .116*clear
        x += .075*clear
    pitch += 4.1*crouch
    yaw -= 6.6*crouch
    roll -= 54*crouch
    aim = turn(yaw,pitch,roll)
    grip(p,"L",(x,y,z),aim,(-.8,-.25,-1))
    # The arrow pass is above centre. The longer lower strand requires
    # slightly less deflection to maintain its length.
    flex = (draw-.176)/.492
    p.bend("High",rx(24.2*flex))
    p.bend("Low",rx(-21.57*flex))
    nock = p.frame("Hand.L") @ (p.joint["Hand.L"]+REST-Y*draw)
    p.place("Nock",nock,aim)

    # Pluck past the cheek, take another shaft from behind the shoulder,
    # bring its point around the outside of the arm and set it onto the rest.
    loose = 31 < tick < 66
    bridge = p.frame("Chest")
    fetch = bridge @ Vector((.292,-.193,1.688))
    palm = nock
    direction = aim
    if loose:
        rows = [(31,.17,.089,1.621,-3,-8),
                (34,.186,-.052,1.632,0,-8),
                (39,.247,-.14,1.589,0,-8),
                (45,*fetch,0,-90),(48,*fetch,0,-90),
                (51,.242,-.338,1.919,153,-74),
                (54,.479,-.148,1.956,126,-67),
                (57,.536,.192,1.79,54,-58),
                (60,.291,.43,1.55,28,-32),
                (63,.014,.405,1.37,0,-29),(66,*nock,yaw,pitch)]
        hx,hy,hz,angle,lift = sample(rows,tick)
        palm = Vector((hx+.085*crouch,hy,hz-.338*crouch))
        direction = turn(angle,lift,roll*smooth((tick-60)/6))
    release = pulse(tick,12,30,45) if shot else 0
    reload = pulse(tick,37,48,62) if shot else 0
    hand = direction @ ry(21+65*release)
    if 31 < tick < 66:
        # Keep the wrist relaxed as the new shaft swings around the shoulder.
        hand = turn(*sample([(31,-3,-7,84-51*crouch),(36,12,-7,61-42*crouch),(44,23,-23,34),
                             (48,19,-34,17),(54,31,-53,8),(60,14,-38,-2),
                             (66,yaw,pitch,roll+21)],tick))
    grip(p,"R",palm+Vector((.017,0,.002)),hand,
         (.83,-.69,-.74+.92*release+1.66*reload))
    shaft = aim
    anchor = nock
    if 42 <= tick < 66:
        shaft = direction
        if tick <= 51:
            q = bridge.to_quaternion() @ ry(25).to_quaternion() @ rx(-90).to_quaternion()
            shaft = q.slerp(direction.to_quaternion(),smooth((tick-48)/3)).to_matrix().to_4x4()
        anchor = p.pos("Hand.R")-Vector((.017,0,.002))
    tip = anchor+shaft.to_3x3()@Y*LENGTH
    p.place("Arrow",tip,shaft)
    # The flying shaft becomes a separate physics object at release.
    if 32 <= tick <= 46:
        p.sizes["Arrow"] = .0002


def fall(actor,s,frame,total):
    """A backward stagger, a buckling knee and a short settling bounce."""
    small = actor == "goblin"
    bow = actor == "bandit_archer"
    t = frame/total
    # Rebuild from the bind hierarchy. Only the two starting grips are
    # borrowed from idle, so the fingers and ears follow their new parents.
    guard = pose(actor,"idle",s,0,total)
    p = Pose(s)
    hip = s.joints["Hips"]
    collapse = smooth(t*1.52)
    buckle = pulse(t,.01,.46,.815)
    rebound = pulse(t,.63,.735,.91)
    roll = (84 if small else 76)*collapse-3*rebound
    rise = 41*pulse(t,.03,.24,.63)
    center = hip + Vector((-.078*collapse, -.46*collapse, -(.36 if small else .716)*collapse))
    p.place("Hips",center,turn(3*collapse,roll-18*buckle,4*collapse))
    p.bend("Spine",rx(7*collapse+17*buckle))
    p.bend("Chest",turn(-7*collapse,8*rise/41-5*rebound,-5*collapse))
    p.bend("Neck",rx((56 if small else 47 if bow else 53)*collapse))
    p.bend("Head",turn(-24*collapse, 9*rise/41+6*rebound-(26 if small else 8)*collapse,12*collapse))
    if small:
        p.bend("Jaw",rx(-6-rise*.61))
        p.bend("Knot",rx(11*buckle-128*collapse))
        for sign, side in SIDES:
            p.bend("Ear."+side,rz(sign*46*collapse))
    if not small and not bow:
        p.bend("Hem",rx(-6*buckle+17*collapse))
    for sign,side in SIDES:
        f = "Foot."+side
        ankle = p.joint[f]
        target = ankle+Vector((sign*.05,-sign*.12,0))
        end = center+Vector((sign*(.259 if small else .344),
                             (.479 if small else .792)-.051*sign,-.109+.04*rebound))
        pole = Vector((sign*(.32+.34*buckle),1,0)).lerp(Vector((sign*.37,.03,1)),collapse)
        p.solve(("Thigh."+side,"Shin."+side,f),target.lerp(end,collapse),pole)
        p.place(f,p.pos(f),turn(sign*19,roll-26*rebound,sign*36*collapse))
        key = "Hand."+side
        last = guard.pos(key)
        rot = guard.frame(key).to_quaternion()
        radius = .565 if small else .788
        new = center+Vector((sign*radius,-.071+.151*sign,.048-.087*collapse+.004*rise))
        if sign>0:
            end_rot = turn(74, -91, 4)
        elif bow:
            end_rot = rx(92) @ rz(85)
        elif small:
            end_rot = turn(-66,15,12)
        else:
            end_rot = turn(-2,88,-3)
        if sign<0 and not bow:
            new.z -= .058
        if bow and sign>0:
            new = center+Vector((.426,.023,.084))
        elif bow:
            new = center+Vector((-.787,-.224,-.069))
        weight = smooth(t*1.38)
        target = last.lerp(new,weight) + Z*(rise*.0071)
        if bow and sign<0:
            # Turn the stave away from the torso before settling it beside the body.
            mid = turn(-61,29,-25).to_quaternion()
            rot = rot.slerp(mid,smooth(t/.35))
            weight = smooth((t-.35)/.32)
        rotation = rot.slerp(end_rot.to_quaternion(),weight).to_matrix().to_4x4()
        grip(p,side,target,rotation,(sign*.61,-.58,-.8+.95*collapse))
    return p
