"""Crossbow, bone staff and the axeman's iron. Built in the imp's bind pose."""

from math import cos, sin, tau

from forge import (
    AMBER,
    BLACK,
    BONE,
    BRASS,
    CLOTH,
    EDGE,
    GOLD,
    GRIP,
    IRON,
    LINEN,
    MINT,
    RED,
    SLATE,
    TEAL,
    WOOD,
    Forge,
    Vector,
    X,
    Y,
    Z,
)


def ferrule(f, y, width, radius, paint=GOLD):
    f.rod((0, y - width / 2, 0), (0, y + width / 2, 0), radius, paint, sides=10)


def wrap(f, start, end, r, count):
    f.rod((0, start, 0), (0, end, 0), r, GRIP)
    for i in range(count):
        y = start + (end - start) * (i + 0.5) / count
        ferrule(f, y, (end - start) * 0.46 / count, r + 0.002, BRASS if i % 2 else WOOD)


def feather(f, a, b, color, width, front=Y):
    a, b = Vector(a), Vector(b)
    off = (b - a).cross(front).normalized() * width
    f.plate(
        [
            a,
            a.lerp(b, 0.33) + off,
            a.lerp(b, 0.64) + off * 0.68,
            b,
            a.lerp(b, 0.58) - off * 0.92,
            a.lerp(b, 0.29) - off * 0.75,
        ],
        front,
        0.009,
        color,
        GRIP,
        0.095,
    )
    f.rod(a, b, 0.005, LINEN, 0.001, 5)


def crossbow(f):
    # The Hatchet bone points down the rail. The moving string and the
    # nocked quarrel are attached in Godot so release uses the actual muzzle.
    stock = [
        (-0.264, 0.049),
        (-0.107, 0.046),
        (-0.052, 0.017),
        (0.24, 0.027),
        (0.41, 0.049),
        (0.41, 0.112),
        (-0.16, 0.112),
        (-0.245, 0.126),
    ]
    f.plate([(0, y, z) for y, z in stock], X, 0.088, WOOD, GRIP)
    for sign in (-1, 1):
        x = sign * 0.041
        f.plate(
            [(x, y, z) for y, z in [(-0.257, 0.05), (-0.199, 0.052), (-0.192, 0.119), (-0.246, 0.129)]],
            X,
            0.018,
            IRON,
            GOLD,
        )
        f.rod((x, -0.092, 0.087), (x, 0.287, 0.087), 0.008, GOLD, 0.005)
        for y in [-0.22, -0.08, 0.068, 0.243, 0.36]:
            f.gem((x * 1.12, y, 0.072), (0.009, 0.012, 0.012), GOLD)
        # Recurved limbs, horn tips, cheek plates and a forged stirrup.
        arm = [
            (0.012, 0.29),
            (0.128, 0.304),
            (0.248, 0.249),
            (0.368, 0.151),
            (0.45, 0.124),
            (0.419, 0.101),
            (0.345, 0.11),
            (0.228, 0.177),
            (0.117, 0.209),
            (0.012, 0.197),
        ]
        f.plate([(sign * s, y, 0.12) for s, y in arm], Z, 0.047, IRON, EDGE, 0.075)
        f.tube(
            [
                (sign * s, y, 0.13)
                for s, y in [(0.056, 0.284), (0.121, 0.282), (0.247, 0.226), (0.36, 0.14), (0.437, 0.115)]
            ],
            [0.009, 0.009, 0.007, 0.006, 0.003],
            GOLD,
            6,
        )
        for s, y in [(0.117, 0.249), (0.338, 0.149), (0.403, 0.126)]:
            f.rod((sign * s, y, 0.087), (sign * s, y, 0.157), 0.017, BRASS)
            f.gem((sign * s, y, 0.159), (0.015, 0.015, 0.008), GOLD)
        f.rod((x * 0.55, -0.094, 0.109), (x * 0.55, 0.39, 0.109), 0.009, SLATE, sides=5)
        f.rod((x * 0.6, 0.34, 0.11), (x * 0.6, 0.34, 0.17), 0.008, IRON)
        f.rod((x * 0.6, 0.34, 0.17), (x * 0.6, 0.34, 0.18), 0.008, AMBER)
        f.tube(
            [(x, 0.37, 0.075), (sign * 0.076, 0.431, 0.073), (sign * 0.058, 0.516, 0.064), (0, 0.528, 0.059)],
            [0.014, 0.013, 0.012, 0.012],
            SLATE,
            6,
        )
    f.rod((0, -0.045, 0.074), (0, 0.011, -0.085), 0.036, GRIP, 0.029)
    f.rod((0, 0.067, 0.042), (0, 0.053, -0.023), 0.012, GOLD, 0.006)
    f.rod((0, 0.152, 0.04), (0, 0.208, 0.04), 0.048, GRIP)
    for y in (-0.11, 0.26, 0.36):
        f.plate(
            [(0, y - 0.017, 0.025), (0, y + 0.016, 0.025), (0, y + 0.016, 0.114), (0, y - 0.017, 0.114)],
            X,
            0.106,
            IRON,
            GOLD,
        )
    f.gem((0, -0.041, 0.114), (0.039, 0.032, 0.029), SLATE)
    # Quiver and high-contrast fletchings read from behind the player.
    f.attach("Spine")
    a, b = Vector((0.12, -0.158, 0.587)), Vector((-0.211, -0.186, 0.97))
    axis = (b - a).normalized()
    f.rod(a, b, 0.075, GRIP, 0.091, 10)
    for u in (0, 0.17, 0.75, 0.98):
        p = a.lerp(b, u)
        f.rod(p - axis * 0.012, p + axis * 0.012, 0.082 + u * 0.012, GOLD if u in (0, 0.98) else CLOTH, sides=10)
    for i in range(5):
        t = tau * i / 5
        p = b + Vector((0.04 * cos(t), 0.051 * sin(t), 0.031 * cos(t)))
        end = p + axis * (0.18 + 0.032 * (i % 3))
        f.rod(p - axis * 0.045, end, 0.01, WOOD, 0.008, 6)
        for side in (-1, 1):
            wing = Vector((side * 0.022, 0.004, side * 0.018))
            f.plate(
                [end - axis * 0.096, end - axis * 0.06 + wing, end + wing, end - axis * 0.012],
                Y,
                0.006,
                LINEN if i % 2 else RED,
            )
    # A leather cap and a brass sight over one eye.
    f.attach("Head")
    f.shell(
        (0, 0.071, 0),
        [(1.116, 0.19, 0.201), (1.192, 0.175, 0.176), (1.251, 0.112, 0.128), (1.277, 0.037, 0.075)],
        CLOTH,
        14,
    )
    f.shell(
        (0, 0.073, 0), [(1.11, 0.198, 0.211), (1.13, 0.205, 0.211), (1.159, 0.202, 0.202)], [BRASS, GRIP, GRIP], 14
    )
    for sign in (-1, 1):
        f.tube(
            [(0, 0.277, 1.128), (sign * 0.095, 0.26, 1.13), (sign * 0.176, 0.18, 1.11), (sign * 0.19, 0.01, 1.117)],
            [0.012, 0.014, 0.013, 0.008],
            BRASS,
            6,
        )
    f.rod((0.086, 0.242, 1.052), (0.086, 0.308, 1.052), 0.076, GRIP, 0.066, 12)
    f.rod((0.086, 0.304, 1.052), (0.086, 0.323, 1.052), 0.068, GOLD, 0.065, 12)
    f.rod((0.086, 0.322, 1.052), (0.086, 0.325, 1.052), 0.051, BLACK, sides=12)
    f.gem((0.086, 0.325, 1.052), (0.044, 0.014, 0.044), ("56bcf3", 0.08, 0.97), 10)
    f.gem((0.103, 0.337, 1.073), (0.011, 0.005, 0.009), BONE)
    feather(f, (0.011, -0.015, 1.225), (-0.121, -0.20, 1.51), RED, 0.053)
    feather(f, (0.011, -0.039, 1.225), (-0.175, -0.25, 1.406), LINEN, 0.038)
    f.gem((0, 0.274, 1.133), (0.031, 0.021, 0.036), GOLD)


def staff(f):
    # The staff is crooked with a split antler around a spirit crystal.
    f.tube(
        [
            (0, -0.59, 0),
            (0.016, -0.38, 0.011),
            (-0.011, -0.17, 0),
            (0, 0.25, 0),
            (-0.023, 0.48, 0.012),
            (0.012, 0.62, 0),
            (0, 0.727, 0),
        ],
        [0.027, 0.032, 0.024, 0.027, 0.039, 0.045, 0.055],
        WOOD,
        9,
    )
    ferrule(f, -0.55, 0.091, 0.038, IRON)
    ferrule(f, -0.49, 0.018, 0.041)
    wrap(f, -0.12, 0.19, 0.029, 9)
    for i in [-0.131, 0.192, 0.233, 0.573, 0.633]:
        ferrule(f, i, 0.021, 0.061 if i > 0.3 else 0.036)
    for s in (-1, 1):
        f.tube(
            [
                (0, 0.65, 0),
                (0.096 * s, 0.713, 0.008),
                (0.149 * s, 0.817, -0.018),
                (0.137 * s, 0.94, -0.01),
                (0.073 * s, 1.047, 0.024),
            ],
            [0.052, 0.049, 0.036, 0.023, 0.002],
            [GRIP, WOOD, BRASS, LINEN, BONE],
            8,
        )
        f.tube(
            [(0.11 * s, 0.733, 0), (0.196 * s, 0.774, 0), (0.245 * s, 0.855, 0)],
            [0.031, 0.019, 0.001],
            [WOOD, LINEN, BONE],
            7,
        )
        f.rod((0.15 * s, 0.804, -0.019), (0.148 * s, 0.839, -0.016), 0.046, GOLD)
        f.rod((0.195 * s, 0.785, 0), (0.197 * s, 0.593, 0), 0.005, GRIP)
        for j in range(3):
            f.gem((0.197 * s, 0.705 - j * 0.053, 0), (0.017, 0.027, 0.016), [TEAL, GOLD, BONE][j])
        f.plate(
            [(0.197 * s, 0.614, 0), (0.17 * s, 0.565, 0), (0.196 * s, 0.461, 0), (0.22 * s, 0.544, 0)],
            Z,
            0.014,
            TEAL,
            GOLD,
        )
    f.gem((0, 0.862, 0), (0.077, 0.147, 0.072), MINT, 6)
    f.gem((0, 0.684, -0.037), (0.08, 0.069, 0.056), BONE, 8)
    for side in (-1, 1):
        f.gem((0.032 * side, 0.694, -0.086), (0.023, 0.018, 0.013), BLACK)
        f.gem((0.032 * side, 0.693, -0.095), (0.009, 0.009, 0.009), MINT)
    for i in range(-2, 3):
        f.rod((0.016 * i, 0.655, -0.072), (0.014 * i, 0.603 + abs(i) * 0.005, -0.079), 0.008, BONE, 0.004, 5)
    mantle(f)


def mantle(f):
    f.attach("Spine")
    for s in (-1, 1):
        # A feather and bone mantle and a narrow, gilded stole.
        for j in range(7):
            t = 0.17 + 0.47 * j
            root = Vector((s * 0.139 * sin(t), 0.142 * cos(t), 0.859))
            tip = Vector((s * (0.116 + 0.225 * sin(t)), 0.232 * cos(t), 0.608 + 0.079 * sin(t)))
            feather(f, root, tip, [TEAL, CLOTH, GRIP][j % 3], 0.062)
            f.gem(root.lerp(tip, 0.42), (0.039, 0.038, 0.043), GOLD if j % 2 else BONE)
        f.tube(
            [(s * 0.134, 0.097, 0.87), (s * 0.102, 0.186, 0.783), (s * 0.049, 0.201, 0.701), (0, 0.173, 0.659)],
            [0.011, 0.012, 0.011, 0.012],
            GOLD,
        )
        for j in range(3):
            f.rod(
                (s * (0.024 + j * 0.042), 0.211 - j * 0.009, 0.714 + j * 0.046),
                (s * (0.018 + j * 0.038), 0.217 - j * 0.008, 0.652 + j * 0.035),
                0.021,
                BONE,
                0.002,
                6,
            )
    f.gem((0, 0.181, 0.646), (0.05, 0.024, 0.078), GOLD)
    f.gem((0, 0.2, 0.649), (0.033, 0.014, 0.054), MINT)
    f.attach("Hips")
    for i in range(10):
        t = tau * i / 10
        a = Vector((0.152 * sin(t), 0.136 * cos(t), 0.506))
        b = Vector((0.205 * sin(t), 0.184 * cos(t), 0.408))
        c = Vector((0.257 * sin(t), 0.212 * cos(t), 0.215 + 0.078 * (i % 2)))
        lateral = Vector((cos(t), -sin(t), 0))
        f.plate(
            [a - 0.044 * lateral, a + 0.044 * lateral, b + 0.061 * lateral, c, b - 0.061 * lateral],
            Z.cross(lateral),
            0.018,
            TEAL if i % 2 == 0 else CLOTH,
            GOLD,
            0.06,
        )
    f.attach("Head")
    for s in (-1, 1):
        for j in range(4):
            t = j * 0.36 + 0.14
            plume = Vector((s * 0.41 * sin(t), -0.138 - j * 0.024, 1.221 + 0.33 * cos(t)))
            a = Vector((s * 0.149 * sin(t), 0.032, 1.169))
            feather(f, a, plume, TEAL if j % 2 == 0 else CLOTH, 0.059)
            feather(f, a.lerp(plume, 0.72), plume, BONE if j % 2 else GOLD, 0.039)
        f.tube(
            [(0, 0.279, 1.139), (s * 0.115, 0.224, 1.164), (s * 0.196, 0.131, 1.173), (s * 0.207, 0.028, 1.213)],
            [0.021, 0.032, 0.024, 0.012],
            GOLD,
        )
        f.tube(
            [(s * 0.228, 0.106, 1.02), (s * 0.258, 0.12, 0.934), (s * 0.271, 0.127, 0.868)],
            [0.011, 0.017, 0.002],
            [GOLD, BONE, LINEN],
            6,
        )
    f.gem((0, 0.278, 1.168), (0.068, 0.032, 0.108), BRASS)
    f.gem((0, 0.304, 1.168), (0.042, 0.021, 0.067), MINT)
    f.gem((0, 0.241, 1.274), (0.022, 0.021, 0.033), BONE)
    # Crown of antler tines that follows the head when the caster bows.
    for s in (-1, 1):
        f.tube(
            [
                (s * 0.19, 0.05, 1.218),
                (s * 0.275, 0.055, 1.28),
                (s * 0.365, 0.08, 1.307),
                (s * 0.408, 0.119, 1.391),
            ],
            [0.04, 0.033, 0.021, 0.001],
            [BRASS, WOOD, LINEN, BONE],
            8,
        )
        f.tube(
            [(s * 0.298, 0.064, 1.282), (s * 0.336, 0.083, 1.373), (s * 0.327, 0.1, 1.432)],
            [0.025, 0.018, 0.001],
            [WOOD, LINEN, BONE],
            7,
        )


def greataxe(f):
    # Bottom hand at zero, front hand slides along the second binding.
    f.rod((0, -0.213, 0), (0, 0.833, 0), 0.032, WOOD, 0.041, 10)
    wrap(f, -0.1, 0.105, 0.034, 6)
    wrap(f, 0.145, 0.422, 0.037, 8)
    for y in [-0.127, 0.106, 0.431, 0.556, 0.806]:
        ferrule(f, y, 0.027, 0.049)
    ferrule(f, -0.181, 0.066, 0.049, IRON)
    f.gem((0, -0.235, 0), (0.053, 0.081, 0.052), SLATE)
    # Faceted crescent blades. A raised spine and bright secondary bevel
    # stay visible as the edge rotates towards the shoulder camera.
    for sign in (-1, 1):
        outline = [
            (0.594, 0.007),
            (0.603, 0.093),
            (0.569, 0.167),
            (0.438, 0.238),
            (0.555, 0.286),
            (0.714, 0.295),
            (0.84, 0.262),
            (0.916, 0.216),
            (0.807, 0.157),
            (0.764, 0.083),
            (0.772, 0.004),
        ]
        f.plate([(0, y, sign * z) for y, z in outline], X, 0.077, SLATE, EDGE, 0.18)
        for side in (-1, 1):
            x = side * 0.04
            f.plate(
                [
                    (x, y, sign * z)
                    for y, z in [
                        (0.638, 0.013),
                        (0.627, 0.125),
                        (0.55, 0.21),
                        (0.717, 0.182),
                        (0.817, 0.214),
                        (0.75, 0.13),
                        (0.724, 0.022),
                    ]
                ],
                X,
                0.013,
                IRON,
                GOLD,
                0.13,
            )
            for y, z in [(0.683, 0.105), (0.684, 0.146), (0.627, 0.173), (0.745, 0.173)]:
                f.gem((x * 1.14, y, sign * z), (0.008, 0.015, 0.013), GOLD)
    f.rod((0, 0.565, 0), (0, 0.812, 0), 0.073, IRON, sides=8)
    f.rod((0, 0.812, 0), (0, 0.949, 0), 0.054, EDGE, 0.001, 5)
    for sign in (-1, 1):
        f.gem((sign * 0.068, 0.688, 0), (0.023, 0.078, 0.073), GOLD, 6)
        f.gem((sign * 0.083, 0.688, 0), (0.018, 0.056, 0.04), RED, 6)
    f.attach("Head")
    for s in (-1, 1):
        f.rod((s * 0.201, 0.029, 1.228), (s * 0.215, 0.04, 1.266), 0.082, BRASS, 0.078)
        f.rod((s * 0.222, 0.047, 1.282), (s * 0.227, 0.055, 1.295), 0.069, GOLD, 0.068)
        f.rod((s * 0.106, 0.268, 0.905), (s * 0.13, 0.305, 0.982), 0.023, BONE, 0.004, 6)
    f.attach("Hips")
    for s in (-1, 1):
        for i in range(3):
            p = s * (0.098 + i * 0.031)
            f.plate(
                [
                    (p - 0.032, 0.122 - 0.036 * i, 0.497),
                    (p + 0.032, 0.122 - 0.036 * i, 0.497),
                    (p * 1.23 + 0.03, 0.143 - 0.036 * i, 0.387),
                    (p * 1.23, 0.155 - 0.036 * i, 0.339),
                    (p * 1.23 - 0.031, 0.139 - 0.036 * i, 0.39),
                ],
                Y,
                0.022,
                IRON,
                GOLD,
            )
    f.plate(
        [
            (-0.061, 0.158, 0.48),
            (0.061, 0.158, 0.48),
            (0.07, 0.184, 0.302),
            (0, 0.187, 0.241),
            (-0.07, 0.184, 0.302),
        ],
        Y,
        0.018,
        RED,
        BRASS,
    )


def armor(rig):
    """Emit independent optional pieces. The game picks a sparse subset per axeman."""
    helmet = Forge(rig)
    helmet.attach("Head")
    helmet.shell(
        (0, 0.086, 0),
        [
            (1.104, 0.198, 0.208),
            (1.142, 0.208, 0.218),
            (1.209, 0.181, 0.172),
            (1.263, 0.115, 0.132),
            (1.292, 0.038, 0.071),
        ],
        IRON,
        12,
    )
    helmet.shell(
        (0, 0.086, 0), [(1.107, 0.203, 0.215), (1.125, 0.22, 0.231), (1.14, 0.216, 0.224)], [GOLD, BRASS, GOLD], 12
    )
    helmet.plate(
        [
            (0, y, z)
            for y, z in [
                (-0.112, 1.129),
                (-0.086, 1.254),
                (0.055, 1.326),
                (0.184, 1.291),
                (0.295, 1.15),
                (0.237, 1.15),
                (0.055, 1.21),
            ]
        ],
        X,
        0.059,
        SLATE,
        GOLD,
    )
    helmet.plate(
        [
            (x, 0.316, z)
            for x, z in [(-0.048, 1.15), (-0.021, 1.029), (0, 0.998), (0.021, 1.029), (0.048, 1.15), (0, 1.2)]
        ],
        Y,
        0.03,
        SLATE,
        GOLD,
    )
    helmet.gem((0, 0.337, 1.133), (0.022, 0.016, 0.027), RED)
    for i in range(4):
        helmet.rod(
            (0, 0.14 - i * 0.069, 1.293 - 0.016 * i),
            (0, 0.126 - i * 0.095, 1.404 - 0.022 * i),
            0.036,
            EDGE,
            0.002,
            6,
        )
    helmet.mesh("Helm")
    for s, suffix in [(-1, "L"), (1, "R")]:
        pad = Forge(rig)
        pad.attach("Arm." + suffix)
        for j in range(2):
            c = (s * (0.237 - j * 0.039), 0.012, 0.746 + 0.068 * j)
            pad.shell(
                c,
                [(0, 0.138, 0.136), (0.026, 0.141, 0.137), (0.097, 0.107, 0.099), (0.114, 0.064, 0.073)],
                [GOLD, IRON, SLATE, IRON],
                10,
            )
            pad.shell(
                c, [(-0.013, 0.138, 0.137), (0.007, 0.145, 0.142), (0.021, 0.142, 0.139)], [BRASS, GOLD, BRASS], 10
            )
            for i in range(5):
                t = i * tau / 5
                pad.gem((c[0] + 0.13 * sin(t), c[1] + 0.128 * cos(t), c[2] + 0.037), (0.012, 0.012, 0.014), GOLD, 5)
        for i in range(3):
            p = Vector((s * (0.198 + 0.058 * i), 0.02, 0.92 - 0.032 * i))
            pad.rod(
                p - Z * 0.028, p + Vector((s * (0.029 + i * 0.042), 0, 0.136 - 0.022 * i)), 0.042, BONE, 0.002, 6
            )
        pad.mesh("Mantle" + suffix)
        guard = Forge(rig)
        guard.attach("Shin." + suffix)
        guard.plate(
            [
                (s * 0.14 + x, y, z)
                for x, y, z in [
                    (0, 0.179, 0.374),
                    (-0.081, 0.146, 0.307),
                    (-0.05, 0.061, 0.142),
                    (0, 0.058, 0.103),
                    (0.05, 0.061, 0.142),
                    (0.081, 0.146, 0.307),
                ]
            ],
            Y,
            0.045,
            SLATE,
            GOLD,
        )
        guard.tube(
            [(s * 0.14, 0.065, 0.131), (s * 0.14, 0.16, 0.286), (s * 0.14, 0.196, 0.358)],
            [0.007, 0.026, 0.004],
            IRON,
            5,
        )
        guard.gem((s * 0.14, 0.177, 0.29), (0.046, 0.025, 0.048), BRASS)
        guard.gem((s * 0.14, 0.197, 0.29), (0.026, 0.012, 0.032), GOLD)
        guard.mesh("Greave" + suffix)
        cuff = Forge(rig)
        cuff.attach("Elbow." + suffix)
        cuff.tube(
            [
                (s * 0.31, 0.001, 0.618),
                (s * 0.312, 0.023, 0.60),
                (s * 0.343, 0.12, 0.535),
                (s * 0.35, 0.144, 0.526),
            ],
            [0.105, 0.11, 0.09, 0.089],
            [BRASS, IRON, SLATE, GOLD],
            9,
        )
        for i in range(2):
            cuff.rod(
                (s * 0.397, 0.04 + i * 0.061, 0.603 - i * 0.04),
                (s * 0.497, 0.021 + i * 0.058, 0.658 - i * 0.051),
                0.03,
                EDGE,
                0.003,
                6,
            )
        cuff.mesh("Vambrace" + suffix)
