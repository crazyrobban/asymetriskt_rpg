"""Static postures for the field, carts and stretchers. See also rest.gd."""
from math import sin, cos, pi, tau
import numpy as np
from mesh import X, Y, Z, WOOL, LEATHER, BRASS, METAL, rx, ry, rz, xyz, rgb, unit, smooth

# The sculpted members of the watch share a single pass in fallen.gdshader.
FLESH, VISAGE, MAIL, HAIR = range(40,44)
SKIN = ['b88d76','8b604c','cea891','aa7e68']
HAIR_TONE = ['766159','35231c','70533e','48291e']
WARDS = ['824238','3d5962','856544','613538']
# Worn hide and dark fittings follow the same dyes as the living watch.
LEATHERS = ['572e19','401b13','301e15','734c2a','120f0c','a27d49','754f2a',
            '453333','38333c','ad8f63','3e3d39','4b3432','555753','a89f81','77766f','705347']


def read(file):
    def array(n, w):
        return np.fromfile(file,'<f4',n*w).reshape(n,w)
    while line:=file.readline():
        layer, surface, vertices, indices = line.decode().split()
        count = int(vertices)
        p, n, c, uv = [array(count,w) for w in [3,3,4,2]]
        ts = np.fromfile(file,'<i4',int(indices)).reshape(-1,3)
        idx, tris = np.unique(ts,return_inverse=True)
        yield layer, int(surface), p[idx], n[idx], c[idx], uv[idx], tris.reshape(-1,3)[:,::-1]


def dressed(layer, surface, p, color, uv, index):
    count = len(p)
    if layer in ('Hands','Neck','Face'):
        # Per-vertex facial occlusion survives the simplification.
        dye = rgb(SKIN[index])*(.24+.76*color[:,0:1])
        kind = VISAGE if layer=='Face' else FLESH
    elif layer in ('Crop','Tucked','Mustache','Lashes','Brows'):
        dye = rgb('231a16' if layer=='Lashes' else HAIR_TONE[index])*(.61+.56*color[:,0:1])
        kind = HAIR
    elif layer in ('Shirt','Pants','Shoes','Gloves'):
        base = WARDS[index] if layer=='Shirt' else '3f3130' if layer=='Pants' else '492e21'
        dye = rgb(base)*(.53+.47*color[:,0:1])
        kind = WOOL if layer in ('Shirt','Pants') else LEATHER
    else:
        style = (color[:,3]*255).round().astype(int)%16
        tones = [rgb(s) for s in LEATHERS]
        tones[7] = rgb(WARDS[index])
        dye = np.array(tones)[style]*(.69+.31*color[:,0:1])
        kind = np.where(style==14,MAIL,np.where(np.isin(style,[5,6,10,12,13]),METAL,LEATHER))
        uv = uv/1000.
    return np.column_stack((dye,np.broadcast_to(kind,count)/255.)),uv


def pose(m, folder, name):
    k = ['veteran','watchman','levy','outrider'].index(name)
    with (folder/(name+'.skin')).open('rb') as binary:
        for layer, sl, p, n, c, tex, faces in read(binary):
            colors,uv = dressed(layer,sl,p,c,tex,k)
            x,h,z = p.T
            reach = np.abs(x)
            # Backs meet the bed of the wagon; settle the heels and elbows.
            shoulder = [.191,.194,.139,.174][k]
            height = np.interp(h,[0,.19,.53,.88,1.36,1.5,1.68],
                               [.084,.101,.123,.14,shoulder,shoulder,[.105,.192,.088,.137][k]])
            y = height-z
            arm = smooth(.286,.398,reach)*smooth(.49,.812,h)
            y -= arm*.042
            forearm = smooth(.223,.355,reach) * (1.-smooth(1.13,1.42,h))
            if k==0:
                y -= forearm*(x>0)*.057
            if k==1:
                y -= forearm*(x<0)*.114
            if k==2:
                y -= forearm*(x>0)*(.129+.063*(1.-smooth(.81,1.13,h)))
            if k==3:
                # The outrider fell forward, head turned to the side.
                y = np.interp(h,[0,.19,.67,1.,1.4,1.65],[.12,.103,.119,.149,.202,.149])+z
                y -= (x<0)*smooth(.443,.718,reach)*.119
            y -= .012
            y = np.where(y<.013,.013*np.exp((y-.013)/.013),y)
            along = (h-.903)*(1 if k!=3 else -1)
            world = xyz(x,y,along)*1000
            normals = unit(n @ rx(90 if k!=3 else -90).T)
            m.panels.append((world,normals,colors,uv,np.zeros(len(world)),None,None,faces+m.count))
            m.count += len(world)
