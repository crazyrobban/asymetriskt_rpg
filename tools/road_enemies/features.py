"""Facial details shared by the road creatures. +Y looks out of the face."""

from math import cos, sin, tau

from sculpt import EYE, FUR, GOLD, SKIN, WET, Vector, basis, mix, radial


def eye(f, center, normal, width, height, pitch, iris, border, lid, roundness=.55, radius=.86, tag=EYE):
    """Convex cornea and sculpted socket. UV gives the iris a circular projection."""
    u,v,n = basis(normal)
    c = Vector(center)
    def point(a, extent, depth):
        x = cos(a)
        y = sin(a)*(1-roundness*abs(x))
        return c + extent*(u*x*width + v*(height*y + pitch*x)) + n*height*depth

    rings = []
    for scale, depth, color in [(1.37, -.47, lid), (1.22, -.04, lid), (1.13,.14,border), (1.,.24,"130f14")]:
        rings.append([f.v(point(a,scale,depth), color, 1-.10*sin(a), kind=SKIN) for a in radial(24)])
    f.bands(rings)
    rings = []
    for scale, depth in [(1.02, -.09), (.999,.23), (.81,.41), (.52,.56), (.2,.64), (.033,.646)]:
        row = []
        for a in radial(24):
            p = point(a, scale, depth)
            uv = ((p-c).dot(u)/(radius*height), (p-c).dot(v)/(radius*height))
            row.append(f.v(p, iris, uv=uv, kind=tag))
        rings.append(row)
    f.bands(rings)
    for sign in (-1, 1):
        p = [point(sign*i*tau/32,1.04,.245) for i in range(17)]
        w = [height*(.046+(.079 if sign==1 else .043)*sin(i*tau/32)) for i in range(17)]
        f.tube(p, w, border if sign==1 else mix(border,lid,.32), 6, across=n, kind=WET)


def ear(f, center, normal, rim, skin, middle, canal, furry=False, ring=None):
    """Cup formed by nested ridges. Rim pairs are offsets on the ear's local plane."""
    ac, up, n = basis(normal)
    c = Vector(center)
    size = max(abs(q[1]) for q in rim)
    rings = []
    for w, z, color in [(.17,-.41,skin), (.71,-.32,skin), (.957,-.14,skin),
                        (1.,.022,skin), (.947,.101,mix(skin,middle,.29)), (.81,.124,middle),
                        (.741,.047,middle), (.62,-.016,mix(middle,canal,.36)), (.36,-.145,canal),
                        (.16,-.16,canal)]:
        row = []
        for x,y in rim:
            p = c + (ac*x + up*y)*w + n*(z*size + (.1*x*x - .12*y*y)/size)
            row.append(f.v(p, color, .97+.12*y/size, kind=FUR if furry and w>.91 else SKIN))
        rings.append(row)
    f.bands(rings)
    if ring:
        i, r = ring
        anchor = f.points[rings[5][i]]
        # Place the hoop using the same local coordinates as this ear.
        p = f.frame.inverted() @ anchor - up*(r*.87) + n*(r*.46)
        f.hoop(p, (n*.79+ac*.65), (r, r*1.35), r*.177, "e0a03b", 15)
        f.oval(p-up*(r*1.35), (r*.29,)*3, "ffda84", 8, 4, kind=GOLD)
