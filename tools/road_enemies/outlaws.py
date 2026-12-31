"""Anatomy for the goblin and human bandits. All landmarks in metres."""

from random import Random

from motion import Skeleton
from sculpt import SIDES, Matrix, Vector, X, Y, Z

# Bow space. The arrow sits just over the gloved knuckles.
REST = Vector((.024, .012, .066))
STRING = Vector((.024, -.164, .066))
LENGTH = .821


def motion(actor):
    from footwork import actions
    small = actor == "goblin"
    s = Skeleton()
    hips, spine, chest, neck, head = [
        (0,0,.604),(0,.006,.704),(0,.027,.805),(0,.079,.977),(0,.16,.988)
    ] if small else [
        (0,0,.976),(0,0,1.094),(0,.003,1.244),(0,.006,1.527),(0,.045,1.607)
    ]
    s.add("Hips", hips, spine)
    s.add("Spine", spine, chest, "Hips")
    s.add("Chest", chest, neck, "Spine")
    s.add("Neck", neck, head, "Chest")
    s.add("Head", head, Vector(head)+Z*.213, "Neck")
    if small:
        s.add("Jaw", (0,.214,1.072), (0,.355,1.039), "Head")
        s.add("Knot", (0,.104,1.27), (0,.013,1.395), "Head")
    for sign, side in SIDES:
        if small:
            s.add("Ear."+side, (sign*.129,.141,1.131), (sign*.327,.006,1.243), "Head")
        hip, knee, ankle, shoulder, elbow, hand = [
            (.106,0,.612),(.123,.067,.34),(.115,0,.072),
            (.189,.054,.92),(.279,.057,.688),(.3,.231,.49)
        ] if small else [
            (.103,0,.971),(.122,.047,.529),(.119,.004,.098),
            (.221,0,1.462),(.33,.009,1.164),(.333,.22,.935)
        ]
        hip, knee, ankle, shoulder, elbow, hand = [
            Vector((sign*x,y,z)) for x,y,z in (hip,knee,ankle,shoulder,elbow,hand)]
        s.add("Thigh."+side, hip, knee, "Hips")
        s.add("Shin."+side, knee, ankle, "Thigh."+side)
        s.add("Foot."+side, ankle, ankle+Y*.133, "Shin."+side)
        s.add("Arm."+side, shoulder, elbow, "Chest")
        s.add("Forearm."+side, elbow, hand, "Arm."+side)
        s.add("Hand."+side, hand, hand+Y*.098, "Forearm."+side)
        if small and side == "L":
            for j in range(3):
                start = hand+Vector(((j-1)*.034,.061,0))
                s.add("Claw%d"%j,start,start+Y*.07,"Hand.L")
    if actor == "bandit_archer":
        grip = s.joints["Hand.L"]
        for sign, label in ((1,"High"),(-1,"Low")):
            s.add(label,grip+Z*sign*.238,grip+Z*sign*.714-Y*.149,"Hand.L")
        s.add("Nock",grip+STRING,grip+STRING+Y*.123,"Hand.L")
        tip = grip+STRING+Y*LENGTH
        s.add("Arrow",tip,tip+Z*.13,"Nock")
    elif not small:
        s.add("Hem", (0,-.139,1.243), (0,-.213,.764), "Chest")
    return s, *actions(actor)


def model(f, actor, rig):
    from faces import portrait
    from outfit import dress
    from arms import equip

    rng = Random({"goblin": 973, "bandit": 481, "bandit_archer": 30}[actor])
    dress(f, rig, actor, rng)
    portrait(f, rig, actor, rng)
    equip(f, rig, actor, rng)
