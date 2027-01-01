"""Store rigid skin weights as normalized bytes in Blender's GLB export."""

from collections import Counter
import json
import struct

import numpy as np

FLOAT = 5126
UNSIGNED_BYTE = 5121


def pack_rigid_weights(path):
    # The character export has a JSON chunk and one embedded geometry buffer.
    data = path.read_bytes()
    magic, version, size, length, chunk = struct.unpack_from("<4sIII4s", data)
    assert (magic, version, size, chunk) == (b"glTF", 2, len(data), b"JSON")
    model = json.loads(data[20:20 + length])
    binary = memoryview(data)[28 + length:]
    assert struct.unpack_from("<I4s", data, 20 + length) == (len(binary), b"BIN\0")
    assert len(model["buffers"]) == 1

    # Keep full precision everywhere a vertex actually blends between bones.
    uses = Counter(a.get("bufferView") for a in model["accessors"])
    packed = {}
    for mesh in model["meshes"]:
        for primitive in mesh["primitives"]:
            index = primitive["attributes"].get("WEIGHTS_0")
            if index is None:
                continue
            accessor = model["accessors"][index]
            if accessor["componentType"] != FLOAT or "sparse" in accessor:
                continue
            key = accessor["bufferView"]
            view = model["bufferViews"][key]
            if uses[key] != 1 or "byteStride" in view or accessor.get("byteOffset", 0):
                continue
            if accessor["type"] != "VEC4" or view["byteLength"] != 16 * accessor["count"]:
                continue
            weights = np.frombuffer(binary, "<f4", 4 * accessor["count"], view.get("byteOffset", 0))
            if np.all((weights == 0) | (weights == 1)):
                packed[key] = (weights * 255).astype("u1").tobytes()
                accessor.update(componentType=UNSIGNED_BYTE, normalized=True)

    if not packed:
        return
    # Keep every other buffer unchanged, including sparse morph targets.
    output = bytearray()
    for key, view in enumerate(model["bufferViews"]):
        start = view.get("byteOffset", 0)
        block = packed.get(key, binary[start:start + view["byteLength"]])
        view.update(byteOffset=len(output), byteLength=len(block))
        output.extend(block)
        output.extend(b"\0" * (-len(output) % 4))
    model["buffers"][0]["byteLength"] = len(output)
    description = json.dumps(model, separators=(",", ":")).encode()
    description += b" " * (-len(description) % 4)
    size = 28 + len(description) + len(output)
    header = struct.pack("<4sIII4s", magic, version, size, len(description), chunk)
    path.write_bytes(header + description + struct.pack("<I4s", len(output), b"BIN\0") + output)
