"""Maren kneels by the last candle. Dress and handkerchief in millimetres."""
from math import pi
import numpy as np
from mesh import (SIDES, LINEN, WOOL, VELVET, BRAID, BRASS, rgb, xyz, smooth, rx, ry)
from craft import GOLD, BRONZE, GREEN, SILK, ENAMEL
from dress import (BARLEY, CREAM, FLAX, MADDER, PORT, PLUM, LEATHER_DYE, waist,
                   give, bodice, sleeve)

INK, DUSK, INDIGO, SILVER, PEARL = '171723', '242439', '303c57', 'c5b88e', 'e6d7bd'


def skirt(m):
    # A trail of wool behind her heels, two soft knees in front. Independent
    # edge and waist curves let the hem stay planted as the torso rocks.
    def fold(a, y, extra=0):
        s, c = np.sin(a), np.cos(a)
        gather = smooth(1080, 564, y)
        t = [536, 559, 598, 634, 695, 787, 850, 939, 997, 1076]
        w = np.interp(y, t, [416, 371, 323, 302, 270, 247, 235, 222, 200, 168])
        front = np.interp(y, t, [478, 430, 404, 387, 345, 297, 240, 176, 147, 131])
        back = np.interp(y, t, [685, 628, 573, 467, 352, 278, 242, 206, 156, 115])
        ripple = (.73*np.cos(23*a+2*gather) + .42*np.sin(8*a-gather)
                  + .51*np.cos(17*a+5*gather) + .4*np.sin(6*a))
        r = (4 + 19*gather)*ripple + extra
        knees = np.exp(-((abs(a)-.45)/.26)**2-((y-706)/108)**2)
        r += 39*knees - 24*np.exp(-(a/.26)**2-((y-667)/106)**2)
        x = (w+r)*s + 26*gather*np.sin(2*a+.5)
        z = (np.where(c > 0, front, back)+r)*c + 13 + 19*gather*np.sin(a)
        return xyz(x, y+gather*(4*ripple+8*np.sin(4*a)), z)
    a = np.linspace(-pi, pi, 153)[None, :]
    steps = np.linspace(536, 1086, 43)[:, None]
    m.grid(fold(a, steps), DUSK, VELVET, wrap=True)
    m.grid(fold(a, np.array([[571], [592], [615]]), 6), INK, BRAID, wrap=True)
    for y in (559, 628):
        m.tube(fold(a[0], y, 5), 3.2, SILVER, WOOL, 6, loop=True)
    apron = np.linspace(-1.04, 1.04, 47)[None, :]
    line = np.linspace(653, 1073, 35)[:, None]
    m.grid(fold(apron, line+12*apron**2, 11), INDIGO, WOOL)
    for k in (0, 2):
        m.tube(fold(apron[0], line[k]+12*apron[0]**2, 14), 2.9, SILVER, WOOL)
    for sign in SIDES:
        m.tube(fold(1.04*sign, line[:, 0]+13, 12), 3., INK, WOOL)


def mourning(m):
    # Local cut of the same low gathered dirndl as the innkeeper's. Keep
    # its embroidered neckline but use widow's colours and a jet pendant.
    with m.at(skin=waist, motion=give):
        bodice(m)
    for sign, side in zip(SIDES, ('Right', 'Left')):
        sleeve(m, sign, side, slippers=False)
    dyes = {MADDER: INK, PORT: INDIGO, PLUM: INK, FLAX: '949079', BARLEY: SILVER,
            CREAM: 'cfc5b2', LEATHER_DYE: '302329', GOLD: 'd6c39d', GREEN: '131523',
            BRONZE: '837568', 'ffe9ce': PEARL, 'ffe9cf': PEARL}
    for _, _, colors, *_ in m.panels:
        key = bytes(np.rint(colors[0, :3]*255).astype('uint8')).hex()
        if key in dyes:
            colors[:, :3] = rgb(dyes[key])
    with m.at(skin=waist):
        skirt(m)
    with m.at(skin='Head'):
        for sign in SIDES:
            with m.at((sign*75, 1646, 9), ry(55*sign)):
                m.ring((0, -6, 1), 8, 1.4, SILVER, BRASS, 13, 5, rx(90))
                m.oval((0, 1, 1), 4, SILVER, BRASS)
                m.oval((0, -16, 1), (5, 7, 5), PEARL, SILK)
                m.oval((0, -26, 1), (4.8, 6.5, 4.8), INK, ENAMEL)


def kerchief(m):
    # The upper fold is pinched between palm and cheek. The pendant corner
    # hangs vertically, independent of the wrist as she wipes her eyes.
    a = np.linspace(-pi, pi, 35)[None, :]
    def fabric(y, extra=0):
        t = smooth(0, -148, y)
        b = a+t*.25
        r = 16+37*t+2.6*np.sin(7*a+.013*y)+3*np.sin(5*a-.021*y)+extra
        return xyz(r*np.sin(b)-11*t, y+32*t*np.sin(a+1.6)+t*8*np.sin(4*a),
                   (.86-.51*t)*r*np.cos(b)-19*t-6*np.sin(t*pi))
    m.grid(fabric(np.linspace(-153., 0, 23)[:, None]), PEARL, LINEN, wrap=True)
    m.oval((0, 0, -2), (26, 27, 21), PEARL, LINEN)
    for y in (-149, -140):
        m.tube(fabric(y, 1.6)[0], 1.6, INDIGO, WOOL, 4, loop=True)
