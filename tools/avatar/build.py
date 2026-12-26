"""Rebuild the shared player asset with Blender 5.3. All coordinates in metres, +Y forward."""
from math import cos, sin, pi
from pathlib import Path
import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
arm = bpy.data.armatures.new("Human")
rig = bpy.data.objects.new("Rig", arm)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")


def bone(name, x, z, parent="", y=0):
    b = arm.edit_bones.new(name)
    b.head, b.tail = (x, y, z), (x, y, z + .1)
    if parent:
        b.parent = arm.edit_bones[parent]


bone("Hips", 0, .92)
bone("Torso", 0, .99, "Hips")
bone("Head", 0, 1.53, "Torso")
SIDES = [(-1, "Left"), (1, "Right")]
for sign, side in SIDES:
    bone(side + "Thigh", sign * .105, .914, "Hips")
    bone(side + "Shin", sign * .105, .485, side + "Thigh")
    bone(side + "Foot", sign * .105, .092, side + "Shin")
    bone(side + "Arm", sign * .224, 1.416, "Torso")
    bone(side + "Forearm", sign * .272, 1.11, side + "Arm")
    bone(side + "Hand", sign * .29, .852, side + "Forearm", .04)
bpy.ops.object.mode_set(mode="OBJECT")

# Runtime material slots. The chest bands and straps use skin on the male shape.
palette = dict(Skin="b97450", Cloth="a12a39", Trim="f3be64", Bra="a12a39",
               Binding="f3be64", Hair="462d24", Iris="558675", Ivory="fff4da",
               Pupil="20191e", Lip="914841", Linen="9a6037", Oak="774629",
               Leather="57301e", Seams="be8141", Wool="83482d", Sole="382220")
materials = {}
for name, color in palette.items():
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*[(v/255)**2.2 for v in bytes.fromhex(color)], 1)
    shader.inputs["Roughness"].default_value = .78
    materials[name] = material


class Part:
    def __init__(self, name):
        self.name = name
        self.points, self.faces, self.slots, self.weights = [], [], [], []
        self.keys = {}

    def ring(self, bone_name, rows, colors, n=16, morph=None, warp=None):
        """Cross sections are (z, radius X, radius Y, offset X, offset Y)."""
        prev = []
        for j, row in enumerate(rows):
            z, rx, ry, x, y = (*row, 0, 0)[:5]
            indices = []
            for i in range(n):
                u, v = cos(i*2*pi/n), sin(i*2*pi/n)
                point = (x + rx*u, y + ry*v, z)
                if warp:
                    point = warp(point, u, v)
                idx = len(self.points)
                indices.append(idx)
                self.points.append(point)
                self.weights.append(bone_name(z) if callable(bone_name) else {bone_name: 1})
                if morph:
                    for key, delta in morph(point, u, v).items():
                        self.keys.setdefault(key, {})[idx] = delta
            color = colors if isinstance(colors, str) else colors[max(0, j-1)]
            if prev:
                for i in range(n):
                    mat = color(i) if callable(color) else color
                    self.faces.append((prev[i-1], prev[i], indices[i], indices[i-1]))
                    self.slots.append(mat)
            else:
                self.faces.append(indices[::-1])
                self.slots.append(color if isinstance(color, str) else "Skin")
            prev = indices
        self.faces.append(prev)
        self.slots.append(color if isinstance(color, str) else "Skin")

    def finish(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points, [], self.faces)
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        scene.collection.objects.link(obj)
        obj.parent = rig
        used = list(dict.fromkeys(self.slots))
        for key in used:
            mesh.materials.append(materials[key])
        for face, color in zip(mesh.polygons, self.slots):
            face.material_index = used.index(color)
        for group in sorted({key for weights in self.weights for key in weights}):
            vg = obj.vertex_groups.new(name=group)
            for i, weights in enumerate(self.weights):
                if weights.get(group, 0) > 0:
                    vg.add([i], weights[group], "REPLACE")
        if self.keys:
            obj.shape_key_add(name="Basis")
            for name, changes in self.keys.items():
                shape = obj.shape_key_add(name=name)
                for i, delta in changes.items():
                    shape.data[i].co[:] = [a+b for a, b in zip(self.points[i], delta)]
        obj.modifiers.new("Armature", "ARMATURE").object = rig


def blend(a, b, weight):
    t = max(0, min(1, weight))
    return {a: 1-t, b: t}


def peak(z, center, width):
    return max(0, 1 - abs(z-center)/width)


def torso_shape(p, u, v):
    z = p[2]
    belly = peak(z, 1.04, .46)
    chest = peak(z, 1.31, .155)
    hips = peak(z, .925, .21)
    upper = peak(z, 1.39, .31)
    return {
        "Female": (u*(.024*hips - .026*upper - .017*peak(z, 1.1, .2)),
                   .035*max(0, v)*chest + .01*hips*v, 0),
        "Fat": (.066*u*belly, (.068*v + .046*max(0, v))*belly, 0),
        "Fit": (.041*u*upper, .032*v*upper + .019*max(0, v)*chest, 0),
    }


# Split at shared cross sections. Each garment replaces the corresponding
# skin, keeping exactly the same joints and shape deltas around every seam.
body, legs, hands, feet = (Part(name) for name in ("Body","Legs","Hands","Feet"))
shirt, pants, gloves, shoes = (Part(name) for name in ("Shirt","Pants","Gloves","Shoes"))
neck = Part("Neck")


def fitted(bare, dressed, bone_name, rows, skin, fabric, n, morph, ease):
    bare.ring(bone_name, rows, skin, n, morph)
    outer = [(z, w+e, d+e, *offset) for (z,w,d,*offset),e in zip(rows,ease,strict=True)]
    dressed.ring(bone_name, outer, fabric, n, morph)


# Anatomical torso and underwear share vertices, including along the top seam.
def straps(i):
    return "Bra" if i in (3, 4, 9, 10, 15, 16, 21, 22) else "Skin"


def shoulder_straps(i):
    return "Bra" if i in (0, 1, 2, 3, 4, 9, 10, 11, 12, 13, 14, 15, 16, 21, 22, 23) else "Skin"


torso_rows = [(.807,.125,.095),(.85,.179,.136),(.923,.186,.139),(.974,.176,.124),
           (.986,.173,.123),(1.019,.164,.119),(1.027,.163,.119),(1.078,.153,.107),
           (1.163,.169,.118),(1.19,.175,.12),(1.204,.18,.122),
           (1.228,.184,.131),(1.298,.206,.15),(1.365,.218,.14),(1.379,.218,.137),
           (1.419,.202,.11),(1.45,.181,.094),(1.483,.104,.079),(1.496,.07,.07)]


def waist(z):
    return blend("Hips", "Torso", (z-.925)/.18)


fitted(legs, pants, waist, torso_rows[:7], ["Cloth"]*3+["Trim","Cloth","Trim"],
       ["Oak"]*3+["Seams","Leather","Seams"],24,torso_shape,[.009,.013,.012,.014,.017,.017,.014])
fitted(body, shirt, waist, torso_rows[6:],
       ["Skin","Skin","Skin","Binding","Bra","Bra","Bra","Binding",straps,straps,shoulder_straps,"Skin"],
       ["Linen"]*11+["Oak"],24,torso_shape,[.012,.024,.016,.014,.014,.014,.014,.014,.015,.017,.017,.012,.01])
shirt.ring("Torso",[(1.478,.107,.099),(1.5,.098,.09),(1.514,.095,.086)],["Oak","Seams"])
# A short placket and buttons follow the front of the chest.
for z,depth in [(1.31,.15),(1.359,.142),(1.399,.126)]:
    shirt.ring("Torso",[(z-.009,.008,.006,0,depth+.014),(z,.012,.009,0,depth+.014),
                        (z+.009,.008,.006,0,depth+.014)],"Trim",10,
               lambda p,u,v: torso_shape(p,0,1))
neck.ring("Torso",[(1.429,.088,.074),(1.522,.069,.069),(1.602,.072,.077,0,.009)],"Skin")

for sign, side in SIDES:
    def arm_shape(p, u, v):
        z = p[2]
        upper = peak(z, 1.31, .39)
        shoulder = peak(z, 1.4, .21)
        return {
            "Female": (-sign*.016 - u*.017*upper,-v*.017*upper,-.014*shoulder),
            "Fit": (.028*sign*upper + u*(upper*.026+.01*shoulder),.032*v*upper,0),
            "Fat": (.041*sign*peak(z,.95,.48) + u*.021*upper,.023*v*upper,0)
        }

    def arm_weights(z):
        if z > 1.26:
            return blend(side+"Arm","Torso",(z-1.42)*4)
        if z < .94:
            return blend(side+"Hand",side+"Forearm",(z-.804)/.09)
        return blend(side+"Forearm",side+"Arm",(z-1.06)/.10)

    def mirror(rows):
        return [(z,w,d,x*sign,y) for z,w,d,x,y in rows]

    arm = mirror([(.727,.032,.038,.29,.066),(.745,.041,.055,.29,.067),(.787,.043,.059,.29,.063),
          (.838,.033,.036,.29,.045),(.883,.034,.037,.289,.039),(.978,.054,.056,.285,.017),
          (1.045,.061,.061,.278,.011),(1.086,.049,.048,.273,0),(1.112,.048,.053,.272,-.004),
          (1.149,.049,.049,.268,0),(1.247,.067,.073,.255,.007),(1.312,.066,.071,.244,0),
          (1.362,.078,.084,.233,0),(1.411,.085,.092,.218,0),
          (1.456,.073,.074,.21,0),(1.474,.034,.04,.2,0)])
    fitted(hands,gloves,arm_weights,arm[:5],"Skin",["Leather","Leather","Oak","Leather"],
           14,arm_shape,[.005,.007,.008,.012,.012])
    fitted(body,shirt,arm_weights,arm[4:],"Skin",["Leather","Oak"]+["Linen"]*9,
           14,arm_shape,[.009,.012,.017,.021,.022,.023,.021,.023,.021,.019,.016,.014])
    thumb = mirror([(.76,.014,.013,.26,.1),(.792,.022,.023,.255,.092),(.822,.015,.017,.26,.067)])
    fitted(hands,gloves,side+"Hand",thumb,"Skin","Leather",8,arm_shape,[.004]*3)

    def leg_shape(p, u, v):
        z=p[2]
        thigh=peak(z,.764,.34)
        calf=peak(z,.35,.21)
        return {
            "Female": (.011*sign*thigh+.007*u*thigh,.008*v*thigh,0),
            "Fat": (.015*sign*thigh + u*(.022*thigh+.012*calf),(.042*thigh+.012*calf)*v,0),
            "Fit": (.009*sign*thigh + u*(.014*thigh+.012*calf),(.021*thigh+.015*calf)*v,0)
        }

    def leg_weights(z):
        if z>.77:
            return blend(side+"Thigh","Hips",(z-.833)/.133)
        if z<.21:
            return blend(side+"Foot",side+"Shin",(z-.066)/.065)
        return blend(side+"Shin",side+"Thigh",(z-.429)/.11)

    leg = mirror([(.055,.042,.053,.106,-.01),(.102,.042,.047,.106,0),(.148,.042,.043,.106,0),
          (.225,.05,.056,.106,-.013),(.342,.067,.075,.106,-.022),(.422,.058,.061,.105,-.008),
          (.464,.057,.061,.105,.004),(.491,.059,.068,.105,.008),(.532,.061,.064,.105,.003),
          (.578,.071,.08,.105,.001),(.707,.09,.109,.105,.002),(.725,.092,.112,.105,.001),
          (.737,.094,.114,.105,0),(.783,.098,.122,.103,0),(.866,.104,.137,.093,-.012),
          (.917,.09,.118,.089,-.007),(.957,.069,.091,.086,0)])
    fitted(legs,pants,leg_weights,leg[2:],["Skin"]*9+["Trim"]+["Cloth"]*4,
           ["Leather","Leather"]+["Oak"]*12,16,leg_shape,
           [.008,.011,.014,.016,.019,.019,.018,.016,.015,.015,.015,.013,.012,.01,.009])
    feet.ring(leg_weights,leg[:3],"Skin",16,leg_shape)
    shoes.ring(leg_weights,mirror([(.064,.061,.084,.106,.007),(.116,.059,.069,.106,.002),
                                  (.128,.064,.071,.106,0),(.148,.064,.069,.106,0)]),
               ["Leather","Oak","Seams"],16,leg_shape)
    shoes.ring(side+"Foot",mirror([(.001,.071,.144,.105,.068),(.021,.072,.146,.105,.068),
                                    (.032,.07,.143,.105,.068),(.072,.067,.136,.105,.065),
                                    (.096,.059,.102,.105,.037),(.114,.055,.064,.105,.006)]),
               ["Sole","Seams","Leather","Leather","Oak"])
    feet.ring(side+"Foot",mirror([(.003,.056,.105,.105,.05),(.03,.061,.11,.105,.05),(.059,.055,.103,.105,.045),
          (.092,.043,.07,.105,.007),(.11,.039,.043,.105,-.006)]),"Skin",12)
    for j in range(5):
        x=.078+j*.015
        y=.157-.006*j
        feet.ring(side+"Foot",mirror([(.004,.008,.018,x,y),(.023,.011,.024,x,y),(.037-.002*j,.009,.019,x,y)]),"Skin",7)
for part in (body,legs,hands,feet,neck,shirt,pants,gloves,shoes):
    part.finish()

# A broad felt traveller's hat with a leather band. Tuck tall hair under it.
hat = Part("Hat")
hat.ring("Head",[(1.714,.13,.142),(1.729,.204,.212),(1.741,.207,.215),
                  (1.748,.131,.142),(1.755,.128,.139),(1.779,.123,.137),
                  (1.785,.122,.136),(1.859,.103,.109,-.012,-.01),
                  (1.874,.074,.086,-.016,-.009)],
         ["Oak","Seams","Oak","Leather","Leather","Seams","Oak","Oak"],24,
         warp=lambda p,u,v: (p[0],p[1],p[2]+.025*u*u*peak(p[2],1.736,.021)))
hat.ring("Head",[(1.755,.019,.009,0,.136),(1.769,.022,.011,0,.136),
                 (1.782,.019,.009,0,.136)],"Trim",8)
hat.finish()
tucked = Part("Tucked")
tucked.ring("Head",[(1.642,.099,.11,0,-.006),(1.699,.104,.115,0,-.006),
                    (1.74,.105,.114,0,-.006)],"Hair",20,
            warp=lambda p,u,v: (p[0],p[1],p[2]+(.076*max(0,v)-.071*max(0,-v))*peak(p[2],1.642,.085)))
tucked.finish()

# Shoulder mantle with a clasp and a pleated, weighted back. The hem flares
# behind the legs when running. The upper folds stay anchored to the torso.
cape = Part("Cape")
cape.ring("Torso",[(1.39,.257,.185),(1.402,.26,.184),(1.46,.222,.135),
                   (1.495,.136,.115),(1.509,.112,.103)],["Seams","Wool","Wool","Leather"],24,torso_shape)
cape.ring("Torso",[(1.404,.014,.009,0,.18),(1.431,.032,.016,0,.158),
                   (1.457,.014,.009,0,.142)],"Trim",12,lambda p,u,v: torso_shape(p,0,1))


def drape(p,u,v):
    x,y,z = p
    flare = max(0,(1.13-z)/.6)
    return (x,y+.067*u*u+.018*cos(5*pi*u),z+.025*flare*u*u)


def cape_shape(p,u,v):
    z=p[2]
    shapes = torso_shape(p,u,-1)
    shapes["Stride"] = (0,-.24*max(0,(1.15-z)/.62),0)
    return shapes


cape.ring(lambda z: blend("Hips","Torso",(z-.94)/.38),
          [(.53,.292,.028,0,-.345),(.547,.29,.028,0,-.34),(.57,.288,.028,0,-.335),
           (.58,.286,.028,0,-.333),(.77,.274,.028,0,-.282),(1.005,.25,.03,0,-.218),
           (1.18,.24,.036,0,-.188),(1.36,.231,.045,0,-.153),(1.445,.171,.033,0,-.094)],
          ["Leather","Wool","Seams"]+["Wool"]*5,48,cape_shape,drape)
cape.finish()

# Face and hair are separate skinned parts. Allow jaw and nose changes independently.
def jaw(p, u, v):
    x,y,z = p
    chin = peak(z,1.602,.073)
    return {"Jaw": (x*.27*chin,.008*chin*v,-.004*chin),
            "Female": (-x*.13*chin,0,.005*chin)}


face = Part("Face")
face.ring("Head",[(1.55,.032,.039,0,.053),(1.57,.062,.071,0,.026),
                  (1.608,.085,.091,0,.009),(1.65,.093,.1,0,.002),
                  (1.679,.092,.101,0,-.004),(1.694,.094,.108,0,-.003),
                  (1.735,.095,.105,0,-.005),(1.769,.082,.09,0,-.009),
                  (1.794,.054,.062,0,-.009),(1.803,.018,.026,0,-.01)],"Skin",20,jaw)
for s,_ in SIDES:
    face.ring("Head",[(1.604,.009,.014,.094*s,-.003),(1.646,.018,.022,.097*s,-.007),
                      (1.672,.016,.018,.098*s,-.012),(1.681,.008,.01,.095*s,-.01)],"Skin",9)
    # Almond eyes, colored irises, pupils and catchlights.
    def eye(p, u, v):
        x,y,z=p
        return (x,y-(abs(x)-.037)*.4,z+.001*s*u)

    x=.037*s
    for color,w,d,h,y,dx,dz in [
            ("Ivory",.021,.009,.008,.092,0,0),("Iris",.008,.005,.0075,.099,0,0),
            ("Pupil",.0045,.002,.005,.103,0,0),("Ivory",.0022,.001,.002,.106,-.003,.003)]:
        z=1.665+dz
        face.ring("Head",[(z-h,w*.25,d*.5,x+dx,y),(z-h*.7,w*.66,d*.78,x+dx,y),
                          (z,w,d,x+dx,y),(z+h*.7,w*.66,d*.78,x+dx,y),
                          (z+h,w*.25,d*.5,x+dx,y)],color,12,warp=eye)
    def brow(p,u,v):
        x,y,z=p
        return (x,y-(abs(x)-.038)*.46,z+.0035*u*s)
    face.ring("Head",[(1.679,.024,.004,x,.096),(1.683,.028,.009,x,.098),
                      (1.689,.023,.005,x,.098)],"Hair",9,warp=brow)
face.ring("Head",[(1.618,.01,.01,0,.102),(1.625,.017,.016,0,.109),
                  (1.638,.012,.018,0,.108),(1.676,.009,.009,0,.097)],"Skin",10,
          lambda p,u,v: {"Nose": (.005*u,.014*peak(p[2],1.632,.045),0)})
face.ring("Head",[(1.59,.01,.003,0,.101),(1.597,.027,.005,0,.1),
                  (1.601,.017,.005,0,.102),(1.604,.008,.003,0,.1)],"Lip",10,jaw)
face.finish()

for style in ["Crop","Sweep","Bob","Ponytail","Bun"]:
    hair=Part(style)
    def cap(p,u,v):
        x,y,z=p
        fringe=(.144 if style in ("Crop","Sweep") else .18)
        t=max(0,(1.775-z)/.105)
        return (x,y,z+t*((max(0,v)**.6)*.054 - max(0,-v)*fringe + .012*cos(u*9)))
    hair.ring("Head",[(1.666,.098,.113,0,-.003),(1.732,.104,.114,0,-.006),
                       (1.772,.089,.104,0,-.012),(1.801,.061,.071,0,-.012),
                       (1.814,.022,.036,0,-.008)],"Hair",24,warp=cap)
    if style=="Sweep":
        for i in range(-2,3):
            x=.031*i
            hair.ring("Head",[(1.71+.007*i,.01,.011,x-.02,.082-abs(x)*.2),
                              (1.763,.03,.046,x,.067-abs(x)*.24),
                              (1.81-abs(x)*.26,.039,.061,x+.012,.038),
                              (1.843-abs(x)*.5,.019,.038,x+.034,-.007)],"Hair",9)
    if style in ("Bun","Ponytail"):
        hair.ring("Head",[(1.742,.044,.032,0,-.084),(1.789,.049,.043,0,-.096),
                          (1.802,.036,.034,0,-.111)],"Trim")
        if style=="Bun":
            hair.ring("Head",[(1.78,.045,.053,0,-.099),(1.806,.077,.068,0,-.093),
                              (1.857,.064,.061,0,-.096),(1.881,.032,.032,0,-.093)],"Hair")
        else:
            hair.ring("Head",[(1.406,.01,.012,.036,-.207),(1.508,.046,.039,.012,-.19),
                              (1.653,.047,.045,0,-.164),(1.744,.042,.044,0,-.152),
                              (1.802,.043,.039,0,-.14),(1.823,.02,.025,0,-.122)],"Hair")
    if style in ("Bob","Ponytail","Bun"):
        for s,_ in SIDES:
            bob=style=="Bob"
            hair.ring("Head",[(1.495 if bob else 1.584,.019 if bob else .004,.061 if bob else .01,.093*s,.023 if bob else .07),
                              (1.573 if bob else 1.652,.036 if bob else .012,.082 if bob else .016,.095*s,0 if bob else .058),
                              (1.705,.028,.088 if bob else .022,.082*s,.005 if bob else .055),
                              (1.766,.022,.046,.071*s,.026)],"Hair",10)
        if style=="Bob":
            hair.ring("Head",[(1.48,.096,.038,0,-.086),(1.579,.119,.065,0,-.071),
                              (1.696,.108,.073,0,-.052),(1.749,.082,.059,0,-.052)],"Hair",14)
    hair.finish()

for style in ["Mustache","Goatee","ShortBeard","FullBeard"]:
    beard=Part(style)
    for s,_ in SIDES:
        beard.ring("Head",[(1.589,.005,.006,.039*s,.097),(1.605,.022,.012,.023*s,.103),
                           (1.614,.02,.01,.018*s,.105),(1.619,.009,.008,.009*s,.105)],"Hair",9,jaw)
    if style!="Mustache":
        long=style=="FullBeard"
        beard.ring("Head",[(1.423 if long else 1.518,.012,.012,0,.114 if long else .079),
                           (1.49 if long else 1.552,.048 if long else .029,.042,0,.089 if long else .071),
                           (1.574,.045,.027,0,.086),(1.594,.035,.01,0,.091)],"Hair",12,jaw)
    if style in ("ShortBeard","FullBeard"):
        beard.ring("Head",[(1.48 if long else 1.53,.042,.047,0,.085 if long else .049),
                           (1.546,.074,.081,0,.035),(1.587,.092,.094,0,.014),
                           (1.61,.093,.086,0,.004)],"Hair",16,jaw,
                   lambda p,u,v: (p[0],p[1],p[2]+.066*abs(u)**3*max(0,(p[2]-1.54)/.07)))
    beard.finish()

bpy.ops.export_scene.gltf(filepath=str(Path(__file__).resolve().parents[2]/"player"/"human.glb"),
                          export_format="GLB",export_animations=False,export_yup=True,
                          export_morph=True,export_morph_normal=True)
