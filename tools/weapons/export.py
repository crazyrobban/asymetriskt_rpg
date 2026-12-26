"""Export the open Blender weapon with its grip at the origin."""
from pathlib import Path

import bpy

source = Path(bpy.data.filepath)
destination = source.parents[2] / "assets" / "weapons" / source.with_suffix(".glb").name
bpy.ops.export_scene.gltf(filepath=str(destination), export_format="GLB",
                          export_animations=False, export_yup=True)
