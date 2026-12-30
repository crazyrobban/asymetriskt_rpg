"""Rebuild the Cinder King from demon_imp.blend in Blender 5.3."""

from pathlib import Path
import sys

import bmesh
import bpy


def join(body, trim):
    # The left-facing reliefs are mirrored in bind space. Restore outward
    # normals before joining them to the painted skin.
    mesh = bmesh.new()
    mesh.from_mesh(trim.data)
    bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
    # Share vertices around a horn, but keep the edges of forged plates.
    mesh.normal_update()
    for face in mesh.faces:
        face.smooth = True
    for edge in mesh.edges:
        edge.smooth = edge.is_manifold and edge.calc_face_angle(3.14) < .82
    mesh.to_mesh(trim.data)
    mesh.free()
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    trim.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()


def main():
    folder = Path(__file__).resolve().parent
    if Path(bpy.data.filepath).name != "demon_imp.blend":
        raise ValueError("Open tools/imp/demon_imp.blend first")
    target = None
    if "--" in sys.argv and "--workfile" in sys.argv:
        target = Path(sys.argv[sys.argv.index("--workfile") + 1]).resolve()
        if target.suffix != ".blend" or target.exists():
            raise ValueError("Choose a new .blend path for the editable copy")
        target.parent.mkdir(exist_ok=True, parents=True)
    sys.path[:0] = [str(folder), str(folder.parent)]
    sys.dont_write_bytecode = True
    import anatomy
    import blade
    import flight
    import movement
    import regalia
    from kit import Smith

    rig = bpy.data.objects["ImpRig"]
    body = bpy.data.objects["Cinder"]
    anatomy.grow(rig, body)
    flight.extend_rig(rig)
    trim = Smith(rig)
    anatomy.muscles(trim)
    anatomy.horns(trim)
    anatomy.jaws(trim)
    regalia.breast(trim)
    regalia.shoulders(trim)
    regalia.cuffs(trim)
    regalia.gauntlets(trim)
    regalia.tassets(trim)
    blade.blade(trim)
    flight.wings(rig, trim)
    join(body, trim.mesh("Relief"))
    rig.data.bones["Hatchet"].name = "Greatsword"
    movement.bake(rig)
    out = folder.parents[2] / "enemies" / "cinder_king" / "king.glb"
    out.parent.mkdir(exist_ok=True, parents=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out),
        export_format="GLB",
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_yup=True,
    )
    print("Cinder King:", len(rig.data.bones), "bones,", len(body.data.vertices), "body vertices")
    if target:
        # Keep the presentation camera, lighting and preview materials out of Godot.
        import studio
        studio.prepare(rig)
        bpy.ops.wm.save_as_mainfile(filepath=str(target), copy=True, compress=True)


if __name__ == "__main__":
    main()
