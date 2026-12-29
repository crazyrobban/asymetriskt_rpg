"""Carrion crow, at rest and in flight. All parts face +Z. One unit is 1 mm."""
from math import cos, sin, pi
import numpy as np
from mesh import (X, Y, Z, SIDES, LEATHER, VELVET, GLAZE, LAMP, METAL, WOOL, BRASS,
                  rx, rz, orient, bezier, unit, tint)

INK = '131622'
FLIGHT = '1c2032'
BLUE = '202a3a'
HORN = '34313a'


def quill(m, a, b, normal, width, colour, camber=3.0):
    """Cambered vanes either side of the shaft. Thin, bevelled leading edges."""
    a, b = np.array(a), np.array(b)
    t = np.array([0, .23, .62, .85, .96, 1])[:, None, None]
    r = np.array([.24, .93, 1., .84, .51, .06])[:, None, None] * width * .5
    u = np.array([-1., -.83, -.045, 0., .045, .83, 1.])[None, :, None]
    wide = unit(np.cross(b-a, normal))
    normal = unit(np.cross(wide, b-a))
    arc = (camber*4*t*(1-t) - r*(.19*u*u + .13*np.abs(u)))
    p = a + t*(b-a) + wide*u*r + arc*normal
    colors = tint(colour, (1. + .17*t + .39*(u == 0) - .21*(np.abs(u) > .95))[..., 0])
    m.grid(p, colors, VELVET)


def crow_feet(m):
    for s in SIDES:
        with m.at((s*42, 0, 0), rz(-s*1.5)):
            m.tube([(0, 100, -29), (0, 81, -31), (0, 10, 4)], [9, 6, 5], HORN, LEATHER, 9)
            for i in range(7):
                m.oval((0, 15+8*i, 1-4*i), (5.5, 2, 6), '444149', LEATHER, 7, 4, rx(-24))
            for f, toe in enumerate([(0, 61), (-22, 38), (23, 36), (-4, -30)]):
                v = np.array([toe[0], 0, toe[1]])
                foot = np.array([0, 9, 4])
                path = [foot, foot + v*.23, foot + v*.56 - 4*Y, foot + v*.77 - 4*Y]
                m.tube(path, [5.2, 4.2, 3.8, 2.6], '37333d', LEATHER, 6)
                m.oval(path[2], (4.6, 4., 4.6), HORN, LEATHER, 7, 4)
                m.tube([path[-1], foot+.90*v-4*Y, foot+v-11*Y], [2.7, 2, .4],
                       '15161e', METAL, 6)


def crow_body(m):
    m.lathe([(91, 4, 6, 0, -23), (95, 31, 56, 0, -29), (112, 52, 94, 0, -25),
             (147, 69, 146, 0, -23), (171, 71, 154, 0, -14), (202, 71, 139, 0, 3),
             (228, 70, 111, 0, 29), (246, 64, 87, 0, 55), (263, 57, 67, 0, 73),
             (287, 49, 56, 0, 86), (309, 37, 45, 0, 98), (329, 15, 18, 0, 103),
             (330, 0, 0, 0, 104)], INK, WOOL, 26)
    for s in SIDES:
        m.oval((39*s, 119, -19), (25, 45, 41), INK, VELVET, 13, 8, rx(25))
        m.oval((54*s, 186, -31), (32, 63, 135), BLUE, VELVET, 18, 12, rx(-14))
        # Long primaries lie on top of a fan of overlapping tail feathers.
        for i in range(5):
            k = i/4
            quill(m, (49*s, 172+9*i, -52), (s*(30+18*k), 77+7*i, -275+16*i),
                  [s,.35,.12], 33, FLIGHT if i % 2 else INK, 32)
        for i in range(8):
            k = i/7
            quill(m, (52*s, 208+5*i, 48-10*i), (s*(79-26*k), 129+6*i, -107-12*i),
                  [s,.2+k*.8,0], 36, BLUE if i % 3 else '26253b', 25)
        for i in range(9):
            k = i/8
            quill(m, (45*s, 215+24*k, 74-69*k), (s*(80-19*k), 152+43*k, -5-91*k),
                  [s,.35,.25], 29, '1c2436' if i % 2 else '202739', 18)
    for i in range(-5, 6):
        quill(m, (i*4, 160, -75), (i*12, 72-2*abs(i), -339+1.23*i*i),
              Y, 29, INK if i % 2 else FLIGHT, 20-abs(i))
    # Narrow pointed hackles at the throat.
    for i in range(-7, 8):
        a = i*.22
        normal = np.array([sin(a), .04, cos(a)])
        quill(m, 43*normal+[0,299,90], 71*normal+[0,209+(i % 3)*11,81],
              normal, 26, INK if i % 2 else '1b1c2a', 8)


def crow_face(m):
    # The neck pivot is 294 above the ground and 105 forward of the feet.
    m.lathe([(-61, 0, 0, 0, 0), (-51, 37, 43, 0, 4), (-24, 53, 65, 0, -4),
             (-4, 58, 76, 0, -4), (26, 54, 72, 0, -10), (49, 45, 58, 0, -12),
             (63, 32, 42, 0, -15), (69, 19, 27, 0, -16), (72, 0, 0, 0, -16)],
            INK, VELVET, 28)
    # Convex upper mandible with a curved tip, lower blade and gape.
    with m.at((0, -6, 31), rx(90)):
        m.lathe([(0, 0, 0, 0, 0), (12, 34, 20, 0, 0), (40, 26, 19, 0, -2),
                 (69, 19, 14, 0, -3), (91, 14, 11, 0, 1), (112, 8, 9, 0, 11),
                 (124, 3, 5, 0, 20), (127, 0, 0, 0, 28)], '292936', LEATHER, 18)
        m.lathe([(0, 6, 4, 0, 20), (17, 26, 14, 0, 20), (62, 16, 8, 0, 22),
                 (94, 10, 7, 0, 23), (119, 0, 0, 0, 23)], '242532', LEATHER, 16)
    for s in SIDES:
        m.tube([(s*33, -21, 43), (s*27, -20, 62), (s*18, -18, 90),
                (s*9, -23, 136)], [1., 2.6, 2., .7], '070914', WOOL, 6)
        m.oval((s*21, -1, 84), (4, 3, 7), '080917', WOOL, 10, 5)
        with m.at((s*46, 9, 27), orient(Y, np.array([s, .025, .49]))):
            m.oval((0, 0, -4), (16, 14, 10), '33353c', LEATHER, 16, 10)
            m.oval((0, 0, 1), (12.2, 11., 7.7), '0b0c19', GLAZE, 18, 10)
            m.oval((0, 0, 4.8), (9.5, 9., 5.2), '855333', BRASS, 16, 8)
            m.oval((0, 0, 8.5), (6.9, 6.9, 2.3), '080911', GLAZE, 16, 8)
            m.oval((-s*2.7, 4.6, 10.1), (1.7, 1.2, .85), 'edf8fa', LAMP, 8, 4)
            m.tube([(-s*15, 9, -3), (0, 14, 0), (s*17, 12, -1)],
                   [3, 6, 2], FLIGHT, VELVET)


def crow_wing(m):
    # Extended right wing. The outer six remiges separate in flight.
    m.oval((95, 0, -26), (125, 22, 95), FLIGHT, WOOL, 14, 8)
    for i in range(13):
        f = i/12
        quill(m, (10+185*f, 0, 20+11*f),
              (46+255*f, 12-45*f, -213+44*f), Y, 59, BLUE if i % 3 else INK, 25)
    for i in range(10):
        f = i/9
        quill(m, (128+33*f, 0, -78+133*f),
              (324 + 168*sin(2.07*f), -48+65*f, -179+268*f), Y, 60,
              FLIGHT if i % 2 else '23293f', 22)
    for i in range(11):
        quill(m, (38+9*i, 4, 56), (60+26*i, -9, -122+13*i), Y, 62, BLUE, 24)
