# Demon Imp

[Watch the encounter](../../docs/screenshots/imp-combat.mp4) or [fight a pack](../../README.md#fighting-demon-imps) in Combat Practice.

## Model and animation

Edit `demon_imp.blend` in Blender 5.3. Keep the 18-bone `ImpRig` and the single skinned mesh `Cinder`. All imps share one material. The `Patina` vertex colors include baked occlusion. Preserve the UV map order when editing the mesh.

- `Grain` maps the existing weathering texture and the markings under the teeth and pupils. They keep the expression readable when Godot simplifies distant meshes.
- `Finish` supplies metalness and roughness in Godot’s UV2. Blender’s V coordinate flips on export. In the [shader](../../enemies/imp_finish.gdshader), values above 0.95 in X mark the mouth and values from 0.95 in Y mark the eyes.

Preview actions on `ImpRig` at 30 fps. Godot imports `Idle-loop` and `Walk-loop` as `Idle` and `Walk`. One 12-frame stride covers 1.4 metres at 3.5 m/s. Keep `Attack` contact on frame 22 to match `windup` in [the scene](../../enemies/demon_imp.tscn).

`Guard` covers frontal strikes from 0.08 to 0.50 seconds. A successful block plays `Deflect` at contact. The attacker's weapon recoils along its incoming arc while the original cooldown continues. `Backstep` lands on frame 9. Keep the root in place so [the controller](../../enemies/demon_imp.gd) can check footing and move the collision capsule.

The 12-frame `Hit` action adds recoil to the current pose. Keep its first and last poses at rest. Animate rotation only and leave the hips and legs unkeyed so the feet stay on their original path. The modifier in `enemies/imp_recoil.gd` applies the animated rotations relative to each bone’s rest pose.

## Imp variants

The [warband](../../docs/screenshots/imp-warband.jpg) uses the same source rig. Edit the equipment in `warband_gear.py` and the grip and footwork keys in `motions.py`. The builder reopens the original Blender file for each export and bakes the hands to the weapon. In Godot, `stature` scales both the art and its scene-local collision capsule.

| Model | Contact frame at 30 fps | In-game checks |
| --- | --- | --- |
| Crossbow | Shoot 27 | The nocked bolt must leave the stirrup when the string snaps. Check the muzzle and string anchors in `crossbow.gd` after changing the stock. |
| Shaman | Attack 22, Mend 32, Raise 75 | Keep the crystal aligned to the spell origin. Interrupt the cast and check that its glow disappears. |
| Axeman | Attack 33 | Keep both hands on the shaft. Each separate plate follows one bone named in `axeman.gd`. Test with and without the helmet. |

## Cinder King

The [Cinder Trial](../../README.md#cinder-trial) uses the same source imp. The [builder](king/build.py) reshapes the skin and extends the rig to 61 bones. Sixteen facial controls move the brows, muzzle and all twelve eyelids. The usual imp export and the warband builder leave the boss alone.

Run from the repository root with Blender 5.3 and Godot 4.8.

```sh
blender --background --factory-startup --disable-autoexec tools/imp/demon_imp.blend \
  --python-exit-code 1 --python tools/imp/king/build.py -- --workfile build/Cinder-King.blend
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 --script tests/smoke.gd
godot --headless --path . --fixed-fps 60 --script tests/cinder_king.gd
godot --headless --path . --fixed-fps 60 --script tests/cinder_face.gd
godot --headless --path . --fixed-fps 60 --script tests/cinder_attacks.gd
godot --headless --path . --fixed-fps 60 --script tests/cinder_duel.gd
```

Omit `-- --workfile build/Cinder-King.blend` for routine rebuilds. The optional copy requires a new filename and opens on the **Wake** action. Select **ImpRig** in the Action Editor to switch moves. Press **F12** for the **Visage** camera at frame 40, or select **Portrait** to see the wings. Godot handles the live gaze, flinches and fire. Commit `enemies/cinder_king/king.glb` alongside builder changes. Keep the optional `.blend` under `build/`.

Edit body landmarks in `king/anatomy.py`, armor in `regalia.py`, the blade in `blade.py` and wing joints and weights in `flight.py`. Keep **Patina**, **Grain** and **Finish** intact. Bake both hands to **Greatsword** with `movement.py`. Update [sequences](king/sequences.py), [contact timing](../../enemies/cinder_king/assault.gd) and [preview markers](king/studio.py) together.

### Face and bite

Shape the skull, brow plates and ears in [visage.py](king/visage.py), the horns and diadem in [crown.py](king/crown.py) and the mouth in [maw.py](king/maw.py). The builder checks for tooth collisions from 0° to 46° in half-degree steps. Adjust the opening order and snarl in [expression.py](king/expression.py). Keep the lids closed in **Dormant**. Godot uses that pose as the limit for hit reactions.

Only rebake the skin when [facial_detail.py](king/facial_detail.py) or its UV layout changes. Run this before the build above and commit `basalt.png`. Keep mipmaps on and use linear data. Red stores surface relief, green holds pigment and blue marks exposed embers. Preserve the region tags documented in [furnace.gdshader](../../enemies/cinder_king/furnace.gdshader).

```sh
blender --background --factory-startup --disable-autoexec tools/imp/demon_imp.blend \
  --python-exit-code 1 --python tools/imp/king/facial_detail.py
```

### Arena audio and combat timing

The seven original sound effects in [assets/audio/cinder_king](../../assets/audio/cinder_king/) were generated with Sound for this encounter. Only `vault.ogg`, the arena ambience, loops.

| Action at 30 fps | Contact or release | Double damage starts |
| --- | --- | --- |
| Reap | Frame 35 through 50, crossing center on 41 | 51 |
| Sunder | Hit on 50, rift reaches full length on 70 | 72 |
| Ashfall | Launch on 34, 57 and 81. Each volley flies for 27 frames. | 109 |

For a future dungeon, instance [king.tscn](../../enemies/cinder_king/king.tscn) once on a flat floor. Leave room for a 14-metre wingspan and keep the actor at unit scale. Assign the room’s **Player** to **target** and include solid walls in the collision mask. The boss wakes on sight within 12 metres or via `awaken()` during physics. He resets if the player leaves his 32-metre leash. Use `defeated` to end combat and `burned_out(point)` for the reward. Keep him out of spawn tables and the shaman’s resurrection groups. The [trial](../../levels/cinder_trial/trial.tscn) demonstrates a single-player encounter.

## Death physics

Weight each weapon to the original `Hatchet` bone. On defeat, `enemies/imp_ragdoll.gd` drives it from a separate rigid body. Check the collision shapes there after changing the rig or weapon. Once all parts settle, the skeleton retains its final pose and the game removes the bodies and joints.

Only settled bodies enter `fallen_imps`. A shaman reserves one body while casting. On success the new controller reuses the fallen model, armor and weapon. `enemies/warband/reclaim.gd` holds the grip fixed in world space while the imp rises and walks to it. Keep the handle origin in the right palm so the weapon can follow the hand through the lift.

The neck, shoulders and hips have separate geometry. Keep those seams free of shared triangles and blended weights so fallen imps can keep their imported levels of detail. Matching elbow or knee cuts share a replacement mesh until the last body is removed.

Call `take_damage(damage, hit_velocity, effective_mass)` with world velocity in metres per second and effective mass in kilograms. For a swinging blade, use the contact point’s velocity through the swing. Punches use the player’s forward direction. Damage determines whether the imp dies, while velocity and mass determine how it falls.

## Rebuild and test

Run from the repository root after saving Blender edits.

```sh
blender --background tools/imp/demon_imp.blend -noaudio --python-exit-code 1 --python tools/imp/export.py
blender --background tools/imp/demon_imp.blend -noaudio --python-exit-code 1 --python tools/imp/build_warband.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/demon_imp.gd
godot --headless --path . --fixed-fps 60 --script tests/imp_combat.gd
godot --headless --path . --fixed-fps 60 --script tests/imp_ragdoll.gd
godot --headless --path . --fixed-fps 60 --script tests/imp_warband.gd
godot --headless --path . --fixed-fps 60 --script tests/imp_shaman.gd
godot --headless --path . --fixed-fps 60 --script tests/gore.gd
```

To rebuild one variant, append `-- crossbow`, `-- shaman` or `-- axeman` to the second Blender command. Commit source changes alongside the affected GLBs in `enemies/` or `enemies/warband/`. The game loads the exports directly, so players do not need Blender.

## Measure pack cost

Run with a graphics driver. Each command creates a temporary warrior and writes `profile.json` in the given folder.

```sh
godot --path . --disable-vsync --fixed-fps 60 --script tools/imp/profile.gd -- out=build/imp-lineup
godot --path . --disable-vsync --fixed-fps 60 --script tools/imp/profile.gd -- live=6 out=build/imp-fight
godot --path . --disable-vsync --fixed-fps 60 --script tools/imp/profile.gd -- live=6 warband out=build/imp-warband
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

### Mixed packs

The `warband` option replaces each hatchet trio with an axeman, crossbow imp and shaman. The live test seeds the equipment rolls and uses the same eight attacks in both fights. The two encounters put different numbers of enemies in the camera's view.

These are three 480-frame runs per group with a warm graphics cache on the same GPU and resolution. Spawn, median and p95 are medians across launches. The last column is the slowest individual frame.

| Six enemies | Spawn (ms) | Median (ms) | p95 (ms) | Worst (ms) |
| --- | ---: | ---: | ---: | ---: |
| Hatchet imps | 3.40 | 2.75 | 3.26 | 6.97 |
| Two warbands | 3.82 | 2.80 | 3.24 | 7.38 |

The practice scene renders the skinned mesh, bolt, spell effects, trails and impact shaders once offscreen with matching light, shadows and fog. With a fresh NVIDIA cache, one mixed run took 9.6 seconds to set up the arena, then peaked at 8.66 ms during combat.
