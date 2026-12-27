"""Pack the CC0 HM08 geometry used by this project. Only needed to refresh anatomy.npz."""

import gzip
import json
import sys
from pathlib import Path

import numpy as np

DATA = Path(sys.argv[1])
OUT = Path(__file__).with_name("anatomy.npz")
GROUPS = json.loads((DATA / "mesh_metadata/basemesh_vertex_groups.json").read_text())
N = GROUPS["body"][0][1] + 1


def group(name):
    return [i for start, end in GROUPS[name] for i in range(start, end + 1)]


def read_mesh():
    vertices, uv, faces = [], [], []
    section = None
    for line in (DATA / "3dobjs/base.obj").read_text().splitlines():
        if line.startswith("v "):
            vertices.append([float(c) for c in line.split()[1:]])
        elif line.startswith("vt "):
            uv.append([float(c) for c in line.split()[1:]])
        elif line.startswith("g "):
            section = line.split()[1]
        elif section == "body" and line.startswith("f "):
            faces.append([[int(i) - 1 for i in pair.split("/")[:2]] for pair in line.split()[1:]])
    quads = np.array(faces, dtype=np.uint16)
    return np.array(vertices), quads[:, :, 0], np.array(uv)[quads[:, :, 1]]


def target(name):
    with gzip.open(DATA / ("targets/" + name + ".target.gz")) as stream:
        rows = np.fromstring(stream.read().decode(), sep=" ").reshape(-1, 4)
    result = np.zeros_like(vertices)
    result[rows[:, 0].astype(int)] = rows[:, 1:]
    return result


def xyz(points):
    # Decimetres, Y up, to Blender metres, +Y forward. The X flip preserves handedness.
    return points[:, [0, 2, 1]] * (-0.1, 0.1, 0.1)


def pack(points):
    # 10 micrometre steps for the source, also across the neutral face.
    return np.rint(points * 100000).astype(np.int32)


vertices, faces, coords = read_mesh()
archive = {"faces": faces, "uv": np.rint(coords * 65535).astype(np.uint16)}
joint_names = ["neck", "head", "pelvis"]
for side in ("l", "r"):
    joint_names.extend(side + "-" + key for key in ["shoulder", "elbow", "hand", "upper-leg", "knee", "ankle"])
    joint_names.extend(f"{side}-finger-{digit}-{segment}" for digit in range(1, 6) for segment in range(1, 5))
archive["joints"] = np.array(joint_names)
for gender in ("male", "female"):
    shape = xyz(vertices + target(f"macrodetails/caucasian-{gender}-young"))
    shape[:, 2] -= shape[:N, 2].min()
    archive[gender] = pack(shape[:N])
    archive[gender + "_joints"] = pack(np.array([shape[group("joint-" + j)].mean(0) for j in joint_names]))
    for code, size in (("fit", "maxmuscle-averageweight"), ("fat", "averagemuscle-maxweight")):
        change = target(f"macrodetails/universal-{gender}-young-{size}")
        archive[gender + "_" + code] = pack(xyz(change[:N]))

# Only the adult proportions, facial controls and expression units used by the game.
targets = {
    "pectoral": ["torso/torso-muscle-pectoral-incr"],
    "dorsi": ["torso/torso-muscle-dorsi-incr"],
    "tone": ["stomach/stomach-tone-incr"],
    "chest_small": ["breast/female-young-averagemuscle-averageweight-mincup-averagefirmness"],
    "chest_large": ["breast/female-young-averagemuscle-averageweight-maxcup-averagefirmness"],
    "chin": ["chin/chin-height-incr"],
    "jaw": ["chin/chin-width-incr"],
    "strong": ["chin/chin-bones-incr"],
    "square": ["head/head-square"],
    "mature": ["head/head-age-incr"],
    "nose": ["nose/nose-scale-depth-incr"],
    "bridge": ["nose/nose-hump-incr"],
    "nose_width": ["nose/nose-scale-horiz-incr"],
    "tip": ["nose/nose-point-width-incr"],
    "mouth": ["mouth/mouth-scale-horiz-incr"],
    "lips": ["mouth/mouth-upperlip-volume-incr", "mouth/mouth-lowerlip-volume-incr"],
    "brow_height": ["eyebrows/eyebrows-trans-up"],
    "brow_angle": ["eyebrows/eyebrows-angle-up"],
    "brow": ["eyebrows/eyebrows-trans-forward"],
    "cheeks": ["cheek/{}-cheek-bones-incr"],
    "ears": ["ears/{}-ear-scale-incr"],
    "eye_spacing": ["eyes/{}-eye-trans-out"],
    "eye_tilt": ["eyes/{}-eye-corner1-up"],
    "eye_size": ["eyes/{}-eye-scale-incr"],
    "eye_open": ["eyes/{}-eye-height2-incr"],
    "arms": ["arms/{}-upperarm-muscle-incr", "arms/{}-lowerarm-muscle-incr"],
}
for key, unit in (("blink", "eye-{}-closure"), ("glare", "eyebrows-{}-down"), ("squint", "eye-{}-slit")):
    targets[key] = [f"expression/units/caucasian/{unit.format(side)}" for side in ("left", "right")]
for code, files in targets.items():
    delta = np.zeros_like(vertices)
    for pattern in files:
        for side in ("l", "r") if "{}" in pattern else ("",):
            delta += target(pattern.format(side))
    archive[code] = pack(xyz(delta[:N]))

# Rigid regions of the hands will be reposed around the game's existing grip.
weights = json.loads((DATA / "rigs/standard/weights.game_engine.json").read_text())["weights"]
for bone, values in weights.items():
    values = np.asarray(values)
    if not values.size:
        continue
    values = values[values[:, 0] < N]
    w = np.zeros(N)
    w[values[:, 0].astype(int)] = values[:, 1]
    archive["weight_" + bone] = np.rint(w * 65535).astype(np.uint16)
np.savez_compressed(OUT, **archive)
print("Packed", len(faces), "body quads into", OUT)
