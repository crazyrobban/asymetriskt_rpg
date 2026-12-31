"""Cross sections, straps and metalwork. +Y is the front seam."""

from math import cos, sin, tau

from motion import rx
from pelt import curve
from sculpt import GOLD, HIDE, LINEN, METAL, Vector, X, Y, Z, mix, radial

BRASS = "c08945"
PALE = "f9d492"
STEEL = "748799"
EDGE = "d1dddf"
IRON = "374252"
DARK = "211c26"
RED = "902c32"
MOSS = "285951"
UMBER = "57312a"
BROWN = "85442e"
TAN = "c47b48"


def hull(f,rows,paint,n=24,steps=2,weights=None,shape=None,kind=None):
    """Ellipses through (z, centre y, x radius, y radius), variable colour and cut."""
    span = tau*max(row[2] for row in rows)
    rings = []
    for z,cy,w,d in curve(rows,steps):
        ring = []
        for j in range(n):
            angle = tau*j/n
            u,v = sin(angle),cos(angle)
            p = Vector((w*u,cy+d*v,z))
            if shape:
                p = shape(p,u,v)
            color = paint(p,u,v) if callable(paint) else paint
            bones = weights(p,u,v) if callable(weights) else weights
            ring.append(f.v(p,color,weights=bones,uv=(span*j/n,p.z),kind=kind))
        rings.append(ring)
    f.bands(rings,repeat=span)
    return rings


def trim(f, profile, width, tint, kind=GOLD, w=None, n=22):
    z,y,a,b = profile
    h = width/2
    hull(f,[(z-h,y,a-.003,b-.003),(z-h*.62,y,a,b),(z+h*.64,y,a,b),
            (z+h,y,a-.003,b-.003)],tint,n,1,weights=w,kind=kind)


def studs(f,profile,r,count=10,color=BRASS):
    z,y,a,b = profile
    for angle in radial(count):
        f.oval((a*sin(angle),y+b*cos(angle),z),(r,r,r),color,7,4,kind=GOLD)


def band(f,start,end,radius,color,kind=HIDE,edge=None,n=15,across=X):
    """A cuff or a tightly wound section of a handle."""
    a,b = Vector(start),Vector(end)
    r,s = radius if isinstance(radius,tuple) else (radius, radius)
    paint = [color,edge or color,edge or color,color,color,edge or color,edge or color,color]
    f.tube([a.lerp(b,t) for t in (0,.03,.063,.078,.922,.937,.97,1)],
           [r*.94,r,r,r,s,s,s,s*.94],paint,n,across,kind=kind)


def strap(f, points, width, body=UMBER, edge=TAN, kind=HIDE, across=X, weights=None):
    """A ribbon with rolled edges and a pair of seams."""
    line = list(map(Vector,points))
    sections = []
    u = Vector(across)
    for i, p in enumerate(line):
        tangent = (line[min(i+1,len(line)-1)]-line[max(i-1,0)]).normalized()
        v = tangent.cross(u).normalized()
        u = v.cross(tangent)
        row = []
        for x,y,c in ((-1,-.12,body),(-1,.11,edge),(-.91,.16,edge),(-.84,.16,body),
                      (-.67,.16,body),(-.64,.18,edge),(-.59,.16,body),(.59,.16,body),
                      (.64,.18,edge),(.67,.16,body),(.84,.16,body),(.91,.16,edge),
                      (1,.11,edge),(1,-.12,body),(.91,-.16,body),(-.91,-.16,body)):
            j = f.v(p+(u*x+v*y)*width*.5,c,weights=weights[i] if weights else None,kind=kind)
            row.append(j)
        sections.append(row)
    f.bands(sections)


def brooch(f, p, a, normal=Y):
    p = Vector(p)
    n = Vector(normal).normalized()
    band(f,p-n*a*.21,p+n*a*.19,a,BRASS,METAL,PALE,16,across=Z)
    f.hoop(p+n*a*.21,n,(a*.86,a*.86),a*.082,PALE,18)
    f.oval(p+n*a*.27,(a*.55,a*.22,a*.55),"853325",10,5,kind=GOLD)


def buckle(f, p, size):
    p = Vector(p)
    for sign in (-1,1):
        for d in (X,Z):
            q = p+sign*d*size
            u = Z if d==X else X
            f.tube([q-u*size*1.08,q+u*size*1.08],size*.166,BRASS,8,across=Y,kind=GOLD)
    f.tube([p-X*size,p+X*size*1.21],size*.128,PALE,7,across=Z,kind=GOLD)


def tooth(f,p,length,side=1):
    from sculpt import BONE
    p = Vector(p)
    f.spike(p,p+Vector((.12*side,.29,-.48))*length,
            p+Vector((side*-.19,.18,-1))*length,length*.21,
            ["855332","c49b62","fcdda2","fff3d3"],kind=BONE)
    band(f,p-Z*length*.089,p-Z*length*.194,length*.218,BRASS,GOLD,PALE,9)
