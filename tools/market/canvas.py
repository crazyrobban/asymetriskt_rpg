"""Striped rain fly, bound scallops and a pleated backdrop for each merchant."""
from math import pi
import numpy as np
from mesh import (X, Y, Z, SIDES, LINEN, WOOL, VELVET, BRAID, BRASS, ROPE, DAMASK,
                  STITCH, WOOD, METAL, WHEAT, SHEARS, xyz, rx, ry, rz, tint)
from timber import GILT, BRONZE, HEMP, IRON, WALNUT, pin

ECRU, GOLD = 'f7e3b2', 'f1b94c'


def tassel(m, point, dye):
    # The same wind weight is shared by the braid, knot, cap and skirt.
    with m.at(point):
        m.tube([(0, 0, 0), (0, -30, 0)], 5, GOLD, ROPE, 6, extra=1)
        m.oval((0, -25, 0), (12, 14, 12), GILT, BRASS, 8, 5, extra=1)
        m.lathe([(-91, 0), (-90, 21), (-81, 19), (-40, 10), (-33, 5)],
                dye, WOOL, 12, extra=1)
        m.ring((0, -43, 0), 11, 3.8, GILT, BRAID, 10, 4, extra=1)


def awning(m, dye, emblem):
    # A catenary-like dip front to back and softer, transverse folds between the seams.
    u = np.linspace(-1, 1, 11)[None, :]
    v = np.linspace(0, 1, 20)[:, None]
    for i in range(-5, 6):
        color = dye if i % 2 else ECRU
        x = i*415+u*207.5
        end = 2907 + .000006*x**2
        belly = np.cos(u*pi*.5)**2
        height = 3621+(end-3621)*v-181*np.sin(pi*v)
        ripple = -23*belly*(.73+.27*np.sin(8*v+i))
        roof = xyz(x, height+ripple, -1710+3420*v)
        top = roof[-1, :, 1][None, :]
        m.grid(roof, color, LINEN, flip=True, extra=.12*np.sin(v*pi))
        # The scallops have a curled free edge and piping on both sides.
        length = (355 if i%2 else 332) + 99*np.cos(pi*.5*u)**1.48

        def edge(t, lift=0):
            return xyz(x, top-t*length, 1710+t*(17+22*np.sin(i*2+u*pi*1.35))+
                       6*np.sin(pi*t)+lift)

        t = np.linspace(1., 0, 8)[:, None]
        m.grid(edge(t), color, emblem, uv=(207.5*u, 195-t*length), extra=t*t)
        hem = np.array([[.97], [.92], [.87]])
        m.grid(edge(hem, 5), 'cf8738' if i%2 else dye, BRAID, extra=hem*hem)
        m.tube(edge(1, 2)[0], 7.4, GOLD, ROPE, 6, extra=1.)
        m.tube(edge(.864, 5)[0], 3.5, GILT, STITCH, 5, extra=.75)
        if i%2:
            tassel(m, edge(1)[0, 5], dye)
        for end_idx in ([0, -1] if i == 5 else [0]):
            m.tube(roof[:, end_idx]+Y*3, 5.2, HEMP, ROPE, 6, extra=.12*np.sin(v*pi))
            seam = edge(t, 2)[:, end_idx]
            m.tube(seam, 5.8, 'e2af62', STITCH, 6, extra=t*t)
            upper = seam[-1]
            m.ring(upper-Y*48+Z*5, 18, 5, BRONZE, BRASS, 12, 5, rx(90))
            pin(m, upper-Y*48+Z*6, 11, IRON)

    # Front and rear battens inside the canvas.
    for y, z in [(2870, 1664), (3569, -1653)]:
        m.tube([(-2326, y, z), (2326, y, z)], 41, WALNUT, WOOD, 12, cap=True)
        for s in SIDES:
            m.oval((s*2325, y, z), (38, 56, 56), BRONZE, BRASS)
            m.tube([(s*1920, y, z), (s*1910, y-82, z*.74)], 21, HEMP, ROPE, 8)
            for i in range(3):
                m.ring((s*(2219+i*21), y, z), 48, 10, HEMP, ROPE, 12, 5, rz(90))


def wall(m, dye):
    # A darker swatch behind the face leaves the sunlit merchandise legible.
    u = np.linspace(-1, 1, 61)[None, :]
    v = np.linspace(0, 1, 16)[:, None]

    def fall(x, t, lift=0):
        fold = np.sin(28*x+1.55*t)+.47*np.sin(47*x-2*t)
        return xyz(x*(714+17*(1-t)), 2377-(1-t)*(1793-68*abs(x)+10*fold),
                   -1026+fold*(17+16*t)+13*np.cos(x*7)+lift)

    m.grid(fall(u, v), tint(dye, .61), DAMASK, extra=.14*(1.-v))
    for sign in SIDES:
        band = sign*np.linspace(.831, .962, 6)[None, :]
        m.grid(fall(band, v, 7), tint(dye, .82), BRAID, flip=sign<0, extra=.14*(1.-v))
        for s in (.827, .966):
            m.tube(fall(sign*s, v[:, 0], 8), 4, GILT, BRAID, 6, extra=.14*(1.-v))
    for x in np.linspace(-.9, .9, 10):
        p = fall(x, 1.)
        m.tube([p-Y*38, p+Y*83, p+Y*83-Z*116], 14, dye, VELVET, 6)
        pin(m, p+Z*11-Y*17, 8, GILT)


def banner(m, dye, emblem):
    """Repeat the canopy mark on the approaches from the other gates."""
    m.tube([(-569, 0, 0), (569, 0, 0)], 24, WALNUT, WOOD, 10, cap=True)
    for s in SIDES:
        m.oval((s*569, 0, 0), (38, 41, 41), BRONZE, BRASS, 10, 5)
        m.ring((s*527, 0, 0), 26, 6, GILT, BRASS, 10, 5, rz(90))
    u = np.linspace(-1, 1, 29)[None, :]
    t = np.linspace(1., 0, 19)[:, None]

    def fall(x, v, lift=0):
        ripple = np.sin(12*x-1.6*v)+.51*np.sin(18*x+v)
        depth = 22*ripple+11*np.cos(8*v+2*x)
        return xyz(x*(472+8*np.sin(4*v)), -77-v*(1240-309*np.abs(x)),
                   11+depth*(.24+v)+lift)

    cloth = fall(u, t)
    weight = .62*t*t
    m.grid(cloth, dye, emblem, uv=(u*199, (cloth[..., 1]+589)*.42), extra=weight)
    for s in SIDES:
        a = np.linspace(.855, .994, 4)[None, :]*s
        m.grid(fall(a, t, 3), tint(dye, .61), BRAID, flip=s<0, extra=weight)
        for k in (.85, 1.):
            m.tube(fall(k*s, t[:, 0], 5), 6, GOLD, STITCH, 5, extra=weight)
    for a in (.96, .91):
        m.tube(fall(u, a, 7)[0], 6, GOLD, STITCH, 5, extra=.62*a*a)
    m.tube(cloth[0], 10, GILT, ROPE, 6, extra=.62)
    m.tube(cloth[-1], 6, GOLD, STITCH)
    for x in np.linspace(-.9, .9, 5):
        h = fall(x, 0.)
        m.tube([h-Y*13, (h[0], -2, 32), (h[0], 29, 0),
                (h[0], -2, -31), h-Y*15-Z*14], 16, dye, WOOL, 7)
        pin(m, h+Z*14, 12, GILT)


def signs(m, dye, emblem):
    with m.at((0, 2310, -1282), ry(180)):
        for s in SIDES:
            m.bar((s*515, 0, -112), (s*515, 0, 0), 34, IRON, METAL, 6, X)
        banner(m, dye, emblem)
    for s in SIDES:
        with m.at((1910*s, 2836, 112), ry(90*s)*.51):
            for x in (-452, 452):
                m.ring((x, 0, 0), 37, 9, BRONZE, BRASS, 12, 5, rz(90))
                m.tube([(x, 28, 0), (x, 384+s*x*.22, 0)], 14, HEMP, ROPE, 7)
            banner(m, dye, emblem)


def green_canvas(m):
    awning(m, '17675a', WHEAT)
    wall(m, '20705f')
    signs(m, '17675a', WHEAT)


def red_canvas(m):
    awning(m, 'a23428', SHEARS)
    wall(m, '942c29')
    signs(m, 'a23428', SHEARS)
