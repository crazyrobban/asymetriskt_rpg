"""Bake tileable height data for the shared Godot skin shader using NumPy."""

from pathlib import Path
import struct
import zlib

import numpy as np


def field(rand, x, y, cols, rows):
    values = rand.standard_normal((rows, cols), dtype=np.float32)
    u, v = x * cols, y * rows
    a, b = np.floor(u).astype(np.int32), np.floor(v).astype(np.int32)
    u -= a
    v -= b
    u *= u * (3 - 2*u)
    v *= v * (3 - 2*v)
    m = (1-u)*values[b % rows,a % cols] + u*values[b % rows,(a+1) % cols]
    n = (1-u)*values[(b+1) % rows,a % cols] + u*values[(b+1) % rows,(a+1) % cols]
    return (1-v)*m + v*n


def bake(size):
    y,x = np.indices((size,size),dtype=np.float32)/size
    rand = np.random.default_rng(160)
    clumps = field(rand,x,y,18,8)
    fibers = field(rand,x,y,98,27)
    pore = field(rand,x,y,452,452)
    # Comb narrow strands through the flow of longer, overlapping locks.
    u = x + clumps*.009 + .0013*fibers
    hair = .50 + .073*field(rand,u,y,76,9) + .107*field(rand,u,y,234,19)
    hair += .125*field(rand,u,y,490,28) + .034*field(rand,u,y,835,35) + .034*pore
    # Folds, shallow creases and fine pores on leather and skin.
    folds = field(rand, x+.011*clumps,y-.007*fibers,49,45)
    skin = .54 + .07*field(rand,x,y,17,17) + .082*field(rand,x,y,166,158)
    skin += .112*pore - .18*np.exp(-78*folds**2)
    a = (x + .0007*clumps)*np.pi*152
    b = (y + .0006*fibers)*np.pi*152
    warp = .5 + .21*np.cos(2*a) + .12*np.sin(b) + .068*fibers
    weft = .5 + .21*np.cos(2*b) + .12*np.sin(a) + .053*clumps
    over = (.5+.5*np.sin(a)*np.sin(b))
    fabric = over*warp + (1.-over)*weft + .06*pore
    return np.clip(np.stack((hair,skin,fabric),axis=-1)*255+.5,0,255).astype(np.uint8)


def chunk(tag, data):
    return struct.pack(">I",len(data)) + tag + data + struct.pack(">I",zlib.crc32(tag+data))


if __name__ == "__main__":
    path = Path(__file__).resolve().parents[2] / "enemies/road/grain.png"
    pixels = bake(1024)
    header = struct.pack(">2I5B",1024,1024,8,2,0,0,0)
    data = zlib.compress(b"".join(b"\0"+row.tobytes() for row in pixels),9)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR",header) + chunk(b"IDAT",data) + chunk(b"IEND",b""))
