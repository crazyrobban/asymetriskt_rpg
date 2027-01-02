# Blackpine Pass enemies

The game uses the five rigged GLBs in [enemies/road](../../enemies/road/). Open [Blackpine Pass](../../README.md#blackpine-pass) to see each rig from any angle and fight it with the same timing.

## Rebuild or edit a model

Run from the repository root with Blender 5.3 and Godot 4.8. The builder writes the selected GLBs and their camera outlines. Keep a copy of any hand edits before rebuilding.

```sh
blender --background -noaudio --factory-startup --disable-autoexec --python-exit-code 1 \
  --python tools/road_enemies/build.py -- --workfiles build/road-rigs
godot --headless --path . --editor --import --quit
godot --headless --path . --fixed-fps 60 --script tests/road_animations.gd
godot --headless --path . --fixed-fps 60 --script tests/road_enemies.gd
godot --headless --path . --fixed-fps 60 --script tests/smoke.gd
```

Choose a **new folder** for `--workfiles`. The packed Blender scenes include the painted mesh, armature, materials, lights, camera and a preview track with contact markers. Scrub the timeline, play the actions in the NLA Editor or use **F12** for a still. The **Read me** text in Blender lists every timeline marker and the corresponding attack times. Only the working files contain the preview track.

Omit `--workfiles build/road-rigs` for game assets alone. Append one or more identifiers from the table to rebuild only those actors. For example, `-- goblin giant_rat` at the end of the Blender command rebuilds two enemies. The optional `--fast` flag skips baked ambient occlusion for drafts.

## Tune the animations

Each rig uses metres, +Y forward and Z up in Blender. Godot faces −Z. Edit the pose keys and two-bone limb targets in `footwork.py`, `followups.py` and `gaits.py`. The builder bakes ordinary actions at 30 fps. Godot imports `Idle-loop` and `Run-loop` as looping **Idle** and **Run**.

| Actor | Attack | Alternate | Contact or release frames, counting from 0 |
| --- | --- | --- | --- |
| `goblin` | Slash | Chop | 17 / 21 |
| `dire_wolf` | Lunge | Snap | 17 / 14 |
| `bandit` | Cleave | Thrust | 21 / 16 |
| `bandit_archer` | Long shot | Low shot | 32 / 24 |
| `giant_rat` | Pounce | Nip | 13 / 16 |

- Keep the two markers in sync with `contact_frame` and `alternate_frame` in the matching enemy scene. Check `chase_speed` against the planted part of **Run**.
- The wolf walks at 1.25 m/s on patrol. Its 11-frame run matches 5.8 m/s. Its **Sleep-loop** keeps the paws grounded. **Pounce** launches on frame 10, lands on 23 and bites on 24. Keep the rig’s lift in `gaits.py` and the forward travel in `dire_wolf.gd` so walls stop a leap.
- Measure blades from **Hand.R** and bites along **Head**. Check each contact on the player capsule and repeat after a sidestep.
- The archer draws the string with **Nock**. **Arrow** marks the release point. The held arrow shrinks at release as the separate projectile leaves the bow.
- `reactions.py` starts **Hit** from the neutral guard. Keep the legs planted. Godot layers the rotation changes over the current action and suppresses them at the instant of contact.
- **Fall** uses the skinned mesh to settle on the floor. Sweep plays the landing, holds it and reverses the action. A visible wolf switches to the jointed body in `wolf_ragdoll.gd` on death. It freezes after settling. An unloaded wolf uses the final fall pose.

## Surface and portraits

`sculpt.py` builds one skinned surface per model. Keep the vertex colors, the grain coordinates in UV and the finish ID and roughness in UV2. Rebuild the shared grain only after editing its generator with `python3 tools/road_enemies/grain.py` and NumPy installed.

`silhouette.py` samples the outside of each action and writes small resources in `enemies/road/portraits/`. These let the camera frame a turn without following each footstep. To refresh the portrait images, run the following with a graphics driver after importing the GLBs.

```sh
godot --path . --audio-driver Dummy --script tools/road_enemies/portraits.gd
godot --headless --path . --editor --import --quit
```

The goblin, wolf, rat and bow effects in `assets/audio/road/` were generated with Sound, trimmed and encoded as mono Ogg Vorbis. They use the SFX volume setting.
