"""Smooth the high-density chest topology into a continuous fitted fabric panel."""

import numpy as np
from anatomy import bell, ramp


def smooth_panel(surface):
    # Regular Laplacian smoothing shrinks the densely sampled centre much more
    # slowly than its surroundings. Instead average by physical area, on a
    # regular 4 mm grid in the bind pose, across every target simultaneously.
    x, y, z = surface.rest.T
    cx = abs(x)
    influence = ramp(0.035, 0.10, y) * ramp(0.185, 0.126, cx) * ramp(1.171, 1.236, z) * ramp(1.425, 1.352, z)
    influence *= ramp(0.19, 0.62, surface.colors[:, 2])
    ids = np.flatnonzero(influence > 0)
    # Integrate each quad's projected area once.
    patch = surface.rest[surface.f][:, :, [0, 2]]
    u = patch[:, 2] - patch[:, 0]
    v = patch[:, 3] - patch[:, 1]
    area = np.abs(u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0])
    weights = np.bincount(surface.f.ravel(), weights=np.repeat(area, 4), minlength=len(x))
    targets = [surface.p, *surface.keys.values()]
    values = np.column_stack((np.ones(len(ids)), *[p[ids] for p in targets]))
    # Do not mirror a shift onto a midline vertex. The source centre
    # loop may be a few micrometres to either side after subdivision.
    side = np.clip(x / 0.018, -1.0, 1.0)
    values[:, 1::3] *= np.sign(x[ids, None])
    radius = 0.019
    grid = 0.004
    pos = np.column_stack((cx[ids], z[ids] - 1.16)) / grid
    cells, cell_ids = np.unique(np.floor(pos + 0.5).astype(int), axis=0, return_inverse=True)
    samples = np.zeros((len(cells), values.shape[1]))
    np.add.at(samples, cell_ids.ravel(), values * weights[ids, None])
    for i in range(0, len(ids), 128):
        ii = ids[i : i + 128]
        dist = (pos[i : i + 128, None, :] - cells[None, :, :]) * (grid / radius)
        kernel = np.exp(-0.5 * np.square(dist).sum(axis=2))
        avg = kernel @ samples
        avg = avg[:, 1:] / avg[:, :1]
        avg[:, 0::3] *= side[ii, None]
        # Do not move the underlying control grid in the projection plane.
        avg[:, [0, 2]] = surface.p[ii][:, [0, 2]]
        for k, target in enumerate(targets):
            amount = influence[ii].copy()
            if k == 0:
                amount *= 0.92 * bell(z[ii] - 1.292, 0.055) * bell(cx[ii] - 0.098, 0.056)
            target[ii] += amount[:, None] * (avg[:, 3 * k : 3 * k + 3] - target[ii])
