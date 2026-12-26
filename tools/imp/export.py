"""Export the rig and all three actions from the editable Blender file."""
from pathlib import Path

import bpy

root = Path(bpy.data.filepath).parents[2]
bpy.ops.export_scene.gltf(
    filepath=str(root / "enemies/demon_imp.glb"),
    export_format="GLB",
    export_animation_mode="ACTIONS",
    export_force_sampling=True,
    export_yup=True,
)
