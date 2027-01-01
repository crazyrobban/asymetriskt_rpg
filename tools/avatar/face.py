"""Eye inserts and hair attached to the face in the same rig space as body.py."""

import numpy as np
import braids
import waves
from anatomy import bell, ramp
from features import beard, beard_line, brows, eyelashes, goatee, moustache
from female_form import EYE_LIFT, EYE_SPREAD
from groom import Scalp, clear_cheeks
from hair import hairline, styles
from surface import join, rigid, strips


def eyes():
    n, m = 48, 30
    a = -np.arange(n) * np.pi * 2 / n
    b = np.linspace(-np.pi * 0.4999, np.pi * 0.4999, m)[:, None]
    sphere = np.stack((np.sin(a) * np.cos(b), np.cos(a) * np.cos(b), np.sin(b) + 0 * a), 2).reshape(-1, 3)
    f = strips(1, m, n, True)
    parts = []
    for side in (-1, 1):
        p = sphere * (0.01765, 0.01642, 0.0166)
        # Convex cornea and a planar iris projection under it.
        p[:, 1] += 0.00068 * bell(np.hypot(p[:, 0], p[:, 2]), 0.005)
        # Recede into the lateral corner of the eye socket.
        p[:, 1] -= 0.00115 * side * sphere[:, 0]
        uv = p[:, [0, 2]] / 0.012 + 0.5
        p += (0.0311 * side, 0.0914, 1.6851)
        keys = {
            "Female": np.tile(((1.61 + EYE_SPREAD) * side, -10.92, 2.24 + EYE_LIFT), (len(p), 1)) * 0.001,
            # Tuck the corneal bulge beneath the lid near full closure.
            "Blink": np.tile((0.0, -0.0038, 0.0), (len(p), 1)),
            "Eye_Spacing": np.tile((0.00702 * side, 0, 0), (len(p), 1)),
            "Eye_Size": sphere * (0.00215, 0.00024, 0.0010),
        }
        # Extend the sclera under the outer canthus. Turn the back of
        # the ellipsoid away from the thinner skin at the temple.
        keys["Female"][:, 0] += 0.00250 * sphere[:, 0]
        keys["Female"][:, 1] -= 0.00081 * sphere[:, 1] + 0.00164 * side * sphere[:, 0]
        keys["Female"][:, 1] -= 0.00134 * ramp(0.44, 0.78, side * sphere[:, 0])
        # Mark the temple side of each eye in the bind pose, independent of head turns.
        colors = np.tile(((side + 1) / 2, 1, 1, 1), (len(p), 1))
        parts.append(rigid(p, f, "Iris", uv=uv[f], keys=keys, colors=colors))
    return join(parts)


def details(face):
    head = Scalp(face)
    # The body uses these channels for clothing. On the head, encode the
    # signed distance to the scalp and beard roots for a soft transition.
    x, y, z = head.p.T
    azimuth = np.arctan2(x, y)
    elevation = np.arctan2(z - 1.68, np.hypot(x, y))
    scalp = np.clip(0.5 + 2.7 * (elevation - hairline(azimuth)), 0, 1)
    u = abs(azimuth) / 1.294
    cheek = ramp(1.087, 0.86, u) * ramp(1.556 + 0.04 * u, 1.574 + 0.029 * u, z)
    beard_mask = cheek * np.clip(0.5 + 21.0 * (beard_line(u) - z), 0, 1)
    # The two root zones never meet above their visibility threshold.
    face.colors[:, 2] = 0.5 + 0.5 * (scalp - beard_mask)
    # Independent seeds keep each groom stable when another style changes.
    seed = np.random.default_rng
    parts = {
        "Eyes": eyes(),
        "Brows": brows(head, seed(4113)),
        "Lashes": eyelashes(head, seed(181)),
        "Mustache": moustache(head, seed(429)),
        "Goatee": goatee(head, seed(157)),
    }
    parts.update(styles(head, seed(621)))
    parts.update(braids.styles(head))
    parts.update(waves.styles())
    clear_cheeks(face, [parts["Bob"], parts["LooseWaves"], parts["Ringlets"]])
    parts["ShortBeard"] = beard(head, seed(837), False)
    parts["FullBeard"] = beard(head, seed(238), True)
    return parts
