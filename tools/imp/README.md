# Demon Imp

[Watch the encounter](../../docs/screenshots/imp-combat.mp4) or [fight a pack](../../README.md#fighting-demon-imps) in Combat Practice.

## Model and animation

Edit `demon_imp.blend` in Blender 5.3. Keep the 18-bone `ImpRig` and the single skinned mesh `Cinder`. All imps share one material. The `Patina` vertex colors include baked occlusion. Preserve the UV map order when editing the mesh.

- `Grain` maps the existing weathering texture and the markings under the teeth and pupils. They keep the expression readable when Godot simplifies distant meshes.
- `Finish` supplies metalness and roughness in Godot’s UV2. Blender’s V coordinate flips on export. In the [shader](../../enemies/imp_finish.gdshader), values above 0.95 in X mark the mouth and values from 0.95 in Y mark the eyes.

Preview actions on `ImpRig` at 30 fps. Godot imports `Idle-loop` and `Walk-loop` as `Idle` and `Walk`. One 12-frame stride covers 1.4 metres at 3.5 m/s. Keep `Attack` contact on frame 22 to match `windup` in [the scene](../../enemies/demon_imp.tscn).

`Guard` covers frontal strikes from 0.08 to 0.50 seconds. A successful block plays `Deflect` at contact. The attacker's weapon recoils along its incoming arc while the original cooldown continues. `Backstep` lands on frame 9. Keep the root in place so [the controller](../../enemies/demon_imp.gd) can check footing and move the collision capsule.

The 12-frame `Hit` action adds recoil to the current pose. Keep its first and last poses at rest. Animate rotation only and leave the hips and legs unkeyed so the feet stay on their original path. The modifier in `enemies/imp_recoil.gd` applies the animated rotations relative to each bone’s rest pose.

## Death physics

Keep the entire hatchet weighted to the `Hatchet` bone. On defeat, `enemies/imp_ragdoll.gd` drives it from a separate rigid body. Check the collision shapes there after changing the rig or weapon. Once all parts settle, the skeleton retains its final pose and the game removes the bodies and joints.

The neck, shoulders and hips have separate geometry. Keep those seams free of shared triangles and blended weights so fallen imps can keep their imported levels of detail. Matching elbow or knee cuts share a replacement mesh until the last body is removed.

Call `take_damage(damage, hit_velocity, effective_mass)` with world velocity in metres per second and effective mass in kilograms. For a swinging blade, use the contact point’s velocity through the swing. Punches use the player’s forward direction. Damage determines whether the imp dies, while velocity and mass determine how it falls.

## Rebuild and test

Run from the repository root after saving Blender edits.

```sh
blender --background tools/imp/demon_imp.blend -noaudio --python-exit-code 1 --python tools/imp/export.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/demon_imp.gd
godot --headless --path . --fixed-fps 60 --script tests/imp_combat.gd
godot --headless --path . --fixed-fps 60 --script tests/imp_ragdoll.gd
godot --headless --path . --fixed-fps 60 --script tests/gore.gd
```

Commit the source and exported `enemies/demon_imp.glb` together. The game loads the GLB directly, so players do not need Blender.

## Measure pack cost

Run with a graphics driver. Each command creates a temporary warrior and writes `profile.json` in the given folder.

```sh
godot --path . --disable-vsync --fixed-fps 60 --script tools/imp/profile.gd -- out=build/imp-lineup
godot --path . --disable-vsync --fixed-fps 60 --script tools/imp/profile.gd -- live=6 out=build/imp-fight
```

The lineup keeps the camera and positions fixed with AI off and animations running. Compare its screenshots before comparing numbers. Each view warms up for 60 frames and measures 240. The table shows median results across three launches per revision on an RTX 4070 SUPER, Godot 4.8 Compatibility, 1920 × 1080 with high shadows. Counts and frame times cover the entire scene, including the HUD.

| Imps | Draw calls before → after | Median frame (ms) | 95th percentile (ms) |
| ---: | ---: | ---: | ---: |
| 0 | 149 → 153 | 1.80 → 1.80 | 2.08 → 2.06 |
| 1 | 221 → 168 | 2.12 → 1.81 | 2.42 → 2.09 |
| 3 | 341 → 174 | 2.76 → 1.86 | 2.94 → 2.12 |
| 12 | 881 → 201 | 5.64 → 2.06 | 7.24 → 2.32 |
| 24 | 1,601 → 237 | 9.48 → 2.31 | 11.69 → 2.57 |

To reproduce the baseline, run the same script by absolute path in a checkout of `37825a9`. The updated model uses one surface and 7,349 imported vertices, down from 20 surfaces and 14,670 vertices.

Use `live=3` or `live=6` for eight seconds of combat with AI, spawning, sword attacks and impacts. Three six-imp trials gave a median frame time of 2.75 ms and a worst frame of 10.65 ms. Arena loading is separate. Preparing the OpenGL shaders there added about 45 ms on this system and reduced the hitch on first contact.
