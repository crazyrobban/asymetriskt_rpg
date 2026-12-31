"""Blender 5.3 entry point for the five road enemies. See README.md."""

import argparse
from pathlib import Path
import sys

import bpy

FOLDER = Path(__file__).resolve().parent
OUTPUT = FOLDER.parents[1] / "enemies" / "road"
ANIMALS = ("dire_wolf", "giant_rat")
ACTORS = (*ANIMALS, "goblin", "bandit", "bandit_archer")


def generate(actor, workfiles, fast):
    from motion import bake
    from reactions import action
    from sculpt import Sculpt
    from silhouette import Silhouette

    if actor in ANIMALS:
        import beasts as design
    else:
        import outlaws as design

    bpy.ops.wm.read_factory_settings(use_empty=True)
    skeleton, actions, contact = design.motion(actor)
    actions["Hit"] = action(actor, actions["Idle-loop"])
    rig = skeleton.create()
    sculpt = Sculpt()
    design.model(sculpt, actor, skeleton)
    mesh = sculpt.finish(rig, ao=0 if fast else .06 if actor in ("goblin", "giant_rat") else .09)
    print(actor, len(mesh.data.vertices), "vertices", len(skeleton.joints), "bones")
    silhouette = Silhouette(sculpt)
    bake(rig, skeleton, actions, sculpt, silhouette)
    silhouette.save(OUTPUT / "portraits", actor)
    target = OUTPUT / (actor + ".glb")
    result = bpy.ops.export_scene.gltf(
        filepath=str(target), export_format="GLB", export_vertex_color="ACTIVE",
        export_animation_mode="ACTIONS", export_force_sampling=True,
        export_frame_range=False, export_yup=True, export_materials="EXPORT",
    )
    if "FINISHED" not in result:
        raise RuntimeError("Export failed for " + actor)
    if workfiles:
        from studio import prepare
        prepare(actor, rig, mesh, contact)
        bpy.ops.wm.save_as_mainfile(filepath=str(workfiles / (actor + ".blend")),
                                 copy=True, compress=True, relative_remap=False)


def main():
    if not bpy.app.background:
        raise ValueError("Use a new Blender process in background mode")
    sys.path.insert(0, str(FOLDER))
    sys.dont_write_bytecode = True
    parser = argparse.ArgumentParser()
    parser.add_argument("actors", nargs="*")
    parser.add_argument("--workfiles", type=Path, help="New directory for editable Blender scenes")
    parser.add_argument("--fast", action="store_true", help="Skip ambient occlusion for test exports")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    if set(args.actors) - set(ACTORS):
        parser.error("Choose from " + ", ".join(ACTORS))
    if args.workfiles:
        args.workfiles = args.workfiles.resolve()
        args.workfiles.mkdir(parents=True, exist_ok=False)
    OUTPUT.mkdir(exist_ok=True, parents=True)
    for name in args.actors or ACTORS:
        generate(name, args.workfiles, args.fast)


if __name__ == "__main__":
    main()
