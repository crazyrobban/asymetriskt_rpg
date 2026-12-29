"""Build the crossbow, shaman and axeman GLBs from demon_imp.blend.

See README.md for the background Blender command. Append -- followed by
one or more role names to export a subset.
"""

import sys
from pathlib import Path

import bpy


def main():
    folder = Path(__file__).resolve().parent
    sys.path.insert(0, str(folder))
    sys.dont_write_bytecode = True

    from forge import Forge, dress_body
    from motions import bake
    from warband_gear import armor, crossbow, greataxe, staff

    source = bpy.data.filepath
    out = folder.parents[1] / "enemies" / "warband"
    kits = {"crossbow": crossbow, "shaman": staff, "axeman": greataxe}
    roles = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else list(kits)
    if not source or not roles or any(role not in kits for role in roles):
        raise ValueError("Open demon_imp.blend and choose crossbow, shaman or axeman")
    out.mkdir(exist_ok=True)
    for role in roles:
        # Reopen the unmodified source between roles, including the original
        # animation tracks used to sample each walk and additive hit reaction.
        bpy.ops.wm.open_mainfile(filepath=source)
        rig = bpy.data.objects["ImpRig"]
        body = bpy.data.objects["Cinder"]
        dress_body(body, role)
        kit = Forge(rig)
        kits[role](kit)
        gear = kit.mesh("Equipment")
        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        gear.select_set(True)
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.join()
        if role == "axeman":
            armor(rig)
        bake(rig, role)
        bpy.ops.export_scene.gltf(
            filepath=str(out / (role + ".glb")),
            export_format="GLB",
            export_animation_mode="ACTIONS",
            export_force_sampling=True,
            export_yup=True,
        )


if __name__ == "__main__":
    main()
