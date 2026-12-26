# Demon Imp

Edit `demon_imp.blend` in Blender 5.3. The file contains the skinned mesh, the hatchet and the 18-bone rig. Use the Action Editor on `ImpRig` to preview `Idle-loop`, `Walk-loop` and `Attack` at 30 fps. Godot strips the loop suffixes on import.

Keep the swing in sync with `windup` in `enemies/demon_imp.tscn`. The hatchet makes contact at frame 22 (0.73 seconds). The walk covers 0.792 metres per cycle. The script adjusts playback speed to match the chase speed.

Run from the repository root after saving Blender edits.

```sh
blender --background tools/imp/demon_imp.blend -noaudio --python-exit-code 1 --python tools/imp/export.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/demon_imp.gd
```

Commit the source and exported `enemies/demon_imp.glb` together. The game loads the GLB directly, so players do not need Blender.
