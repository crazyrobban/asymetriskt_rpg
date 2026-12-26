# Demon Imp

Edit `demon_imp.blend` in Blender 5.3. The file contains the skinned mesh, the hatchet and the 18-bone rig. Use the Action Editor on `ImpRig` to preview `Idle-loop`, `Walk-loop`, `Attack` and `Hit` at 30 fps. Godot strips the loop suffixes on import.

The 12-frame `Hit` action adds recoil to the current pose. Keep its first and last poses at rest. Animate rotation only and leave the hips and legs unkeyed so the feet stay on their original path. The modifier in `enemies/imp_recoil.gd` applies the animated rotations relative to each bone’s rest pose.

Keep the swing in sync with `windup` in `enemies/demon_imp.tscn`. The hatchet makes contact at frame 22 (0.73 seconds). The walk covers 0.792 metres per cycle. The script adjusts playback speed to match the chase speed.

## Death physics

Keep the entire hatchet weighted to the `Hatchet` bone. On defeat, `enemies/imp_ragdoll.gd` drives it from a separate rigid body. Check the collision shapes there after changing the rig or weapon. Once all parts settle, the skeleton retains its final pose and the game removes the bodies and joints.

Call `take_damage(damage, hit_velocity, effective_mass)` with world velocity in metres per second and effective mass in kilograms. For a swinging blade, use the contact point’s velocity through the swing. Punches use the player’s forward direction. Damage determines whether the imp dies, while velocity and mass determine how it falls.

## Rebuild and test

Run from the repository root after saving Blender edits.

```sh
blender --background tools/imp/demon_imp.blend -noaudio --python-exit-code 1 --python tools/imp/export.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/demon_imp.gd
godot --headless --path . --fixed-fps 60 --script tests/imp_ragdoll.gd
```

Commit the source and exported `enemies/demon_imp.glb` together. The game loads the GLB directly, so players do not need Blender.
