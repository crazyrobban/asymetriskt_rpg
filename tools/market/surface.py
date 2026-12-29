"""Pack a millimetre-scale Mesh into the binary input for surface.gd."""
import numpy as np
import subprocess
from mesh import Mesh


def bake(folder, name, build, shade):
    obj = Mesh()
    build(obj)
    columns = list(zip(*obj.panels))
    skinned = bool(obj.binds)
    if skinned and any(indices is None for indices in columns[5]):
        raise ValueError(f'{name} has unbound panels')
    p, n, colors, uv, extra, bones, weights, triangles = [
        np.concatenate(column) if column[0] is not None else None for column in columns]
    # A 1/32768 m grid preserves sub-millimetre stitches and keeps the
    # low bits of repeated positions and UVs compressible in the .res.
    p = np.rint(p * 32.768) / 32.768
    uv = np.rint(uv * 32768.) / 32768.
    a, b, c = p[triangles].transpose(1, 0, 2)
    triangles = triangles[np.linalg.norm(np.cross(b-a, c-a), axis=1) > 1e-6]
    for attr in (p, n, colors, uv, extra):
        assert np.isfinite(attr).all(), name
    # The collapsed poles of sewn and turned parts can leave unused vertices.
    used, remap = np.unique(triangles.ravel(), return_inverse=True)
    triangles = remap.reshape(-1, 3)
    p, n, colors, uv, extra = (v[used] for v in (p, n, colors, uv, extra))
    if skinned:
        bones, weights = bones[used], weights[used]
    assert np.allclose(np.linalg.norm(n, axis=1), 1.), name
    header = np.array([len(p), len(triangles)], dtype='<u4')
    ao = np.ones(len(p))
    if shade:
        data = (header.tobytes() + p.astype('<f4').tobytes() + n.astype('<f4').tobytes() +
                triangles.astype('<u4').tobytes())
        result = subprocess.run([folder/'occlusion'], input=data, stdout=subprocess.PIPE, check=True)
        ao = np.rint(np.frombuffer(result.stdout, dtype='<f4') * 255.) / 255.
    # The human rig faces -Z. Godot front faces use clockwise winding.
    axis = [-1, 1, -1] if skinned else [1, 1, 1]
    with (folder/(name+'.data')).open('wb') as f:
        f.write((' '.join(obj.binds)+'\n').encode())
        header.tofile(f)
        for array in (p*axis*.001, n*axis, colors.clip(0, 1), uv, np.column_stack((ao, extra))):
            array.astype('<f4').tofile(f)
        if skinned:
            bones.astype('<i4').tofile(f)
            weights.astype('<f4').tofile(f)
        triangles[:, ::-1].astype('<i4').tofile(f)
