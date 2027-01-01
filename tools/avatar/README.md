# Shared player model

The game, inventory, character editor and co-op players use [human.glb](../../player/human.glb) with the materials in [human.gd](../../player/human.gd). Players need only Godot 4.8. The combat practice raider keeps its separate hooded model.

## Rebuild the assets

Run these commands from the repository root with Blender 5.3 and Godot 4.8. Change the generator and commit the regenerated assets. Blender includes the required NumPy version. The build packs rigid bone weights as normalized bytes in `human.glb`. It keeps floating-point weights on any surface that blends bones.

```sh
# Bake skin relief, facial lines, muscle shading and hair fibres after changes to those maps.
blender --background --factory-startup -noaudio --python-exit-code 1 --python tools/avatar/detail.py
# Rebuild the mesh, rig, clothing, hair and morph targets.
blender --background --factory-startup -noaudio --python-exit-code 1 --python tools/avatar/build.py
godot --headless --path . --import
# Refresh Astrid, Maren and the distant residents from the imported face.
godot --headless --path . --script tools/avatar/bake_portraits.gd
godot --headless --path . --script tools/havens/crowd.gd
godot --headless --path . --fixed-fps 60 --script tests/appearance.gd
godot --headless --path . --fixed-fps 60 --script tests/locomotion.gd
godot --headless --path . --fixed-fps 60 --script tests/hair_motion.gd
godot --headless --path . --fixed-fps 60 --script tests/inventory.gd
godot --headless --path . --fixed-fps 60 --script tests/cloak.gd
```

Run these checks with a graphics driver. On Linux, add `--display-driver x11` before `--script` if Wayland suspends the window.

```sh
godot --path . --disable-render-loop --fixed-fps 60 --audio-driver Dummy --script tools/avatar/preview.gd
godot --path . --disable-render-loop --fixed-fps 60 --audio-driver Dummy --script tests/eyelids.gd
godot --path . --disable-render-loop --audio-driver Dummy --script tests/tavern_portrait.gd
```

The preview uses the editor scene and lighting. It writes all eight portraits, [two angles of Scout](../../docs/screenshots/scout-portrait.png), [lip close-ups at rest and smiling](../../docs/screenshots/scout-lips.png), full-body views of [Veteran](../../docs/screenshots/veteran-body.png) and [Scout](../../docs/screenshots/female-turnaround.png), and a [four-shape comparison](../../docs/screenshots/face-shapes.png) to `build/portraits/`.

Run the two blink checks with both `--rendering-method gl_compatibility` and `--rendering-method forward_plus`. The tests turn the eye inserts green, check for exposed pixels during a blink and confirm that both eyes reopen. They cover 1,020 class and slider views, 90 shopkeeper views, 120 preset views and 224 views of Astrid and Maren. The editor check also turns all 11 hairstyles at both height limits to catch cropped crowns.

## Shape and appearance

- `anatomy.py` fits the source forms to the existing combat rig in metres, with +Y forward and Z up in Blender. `body.py` sculpts the head, body and corrective shapes. `panels.py` smooths the covered chest. `surface.py` subdivides the mesh and keeps high resolution at the cuffs while reducing finger and toe geometry.
- `muscle.py` sculpts the torso and limbs. `body.py` finishes all eight combinations of gender, fitness and body fat before cutting clothing. `human.gd` interpolates between complete shapes so the surface normals follow the build. Keep the weights in `apply()` in sync with `finish_physiques()`.
- `female_form.py` sculpts the neutral face after subdivision and shapes the four female builds before cutting clothing. Its [face shapes](../../docs/screenshots/face-shapes.png) combine with the individual sliders. Oval uses no extra weight. Heart, Round and Angular activate one `Contour_*` morph each.
- Shape the mouth in `female_form.py` and keep the two edges together. The `lip_surface()` shader follows the original lip seam at `UV2.y = 1.610` through each expression. Run `tests/appearance.gd` to check contact and projection at minimum, default and maximum fullness.
- Keep `Cheek_Pad` and `Jaw_Line` at zero for the neutral female face (cheeks 40, jaw 35). During a blink, drive `Lid_Seal` on both the face and lashes with the same weight as `Blink`. The eye mesh uses the red vertex channel to tell the shader which side faces the temple.
- Define limits, palettes and stable style names in [appearance.gd](../../characters/appearance.gd). Append palette entries to preserve old saves. Add the control to [customizer.gd](../../characters/customizer.gd). Keep the 13 facial sliders in `FACE_REST` as absolute percentages in slots and co-op messages. The mesh contains the neutral face. `Human.apply()` converts each slider to a signed weight with `(value - rest) / 100.0`. Keep the same offsets on the eyes, brows and lashes. Use **Warrior → Face presets → Veteran**, set **Body fat** to **15%**, then open **Details** for the [portrait](../../docs/screenshots/character-portrait.png).
- The female form uses the `Breast_Size` shape on the covered torso, shirt and cape. Old saves default to 40%. A male draft has no control and always applies zero weight. Changing gender during editing keeps the selected size available if you switch back.
- `face.py`, `features.py`, `groom.py` and `hair.py` build the eyes and hair. Project roots onto the face and interpolate the local morphs so brows and lashes follow eyelid motion. Keep `Focus`, `Blink` and both hands’ `Relax` and `Clench` controls independent of saved sliders.

## Materials and clothing

The first UV channel follows the source atlas. The second stores rest X + 0.5 and height. Vertex red stores occlusion and green encodes depth. On the face, blue stores scalp coverage above 0.5 and beard coverage below it. Alpha stores the change in occlusion between the neutral and female sculpts. Elsewhere blue and alpha carry the arm and strap masks and nail beds. These coordinates keep scars, freckles, skin relief and seams attached to the moving mesh. Keep mipmaps enabled on the textures in `player/skin/`. The shaders use `palette.gdshaderinc` to convert swatch colors between Compatibility and linear renderers.

`detail.py` bakes the small-scale muscle folds and hair masks from `body_detail.py` into `body_detail.png`. The shader samples this map using unposed coordinates, keeping the detail in place through a bend.

`wardrobe.py` cuts the shirt, gloves and pants from the same boundary loops as the skin. The build checks positions, weights and morphs on both sides of each cut. Register replacement sections in [gear.gd](../../inventory/gear.gd). Preserve item names, multiplayer bit values and icon ordering.

The body and shirt share the arm shapes in `muscle.py`. After solving hand positions, `human.gd` measures each elbow bend and shoulder lift to drive `Flex` and `Reach`. Test with a straight punch and a raised guard.

The cape has a shoulder yoke, a clasp and a simulated panel. Its lift shapes follow the upper arms after the grip solver runs. Tune the pins and clearance in [cloak.gd](../../player/cloak.gd). Keep its 7 × 9 grid in sync with [cloak.gdshader](../../player/cloak.gdshader).

## Hair motion

`braids.py` weaves the plaits and `waves.py` builds the [loose styles](../../docs/screenshots/hairstyles.jpg). Pin roots to Head and bind moving ends in `hair_rig.py`. Match the active chain lengths in [hair_motion.gd](../../player/hair_motion.gd). Hats and helmets switch to tucked hair and reset the springs.

The chains follow head acceleration locally on each peer. They use the torso, armor and cape as clearance guides. Check [hair in motion](../../docs/screenshots/female-walk.mp4) from behind with and without a cape. Try **Preview walk** in the customizer and rotate the character while the hair settles.

## Pose checks

Rotate the preview at both ends of each slider. Check the nose and lips in profile, the brow line under each hairstyle and garment seams during crouches and overhead attacks. The locomotion test exercises five characters across the three class builds, including female walks at 1.35, 1.8 and 3.4 m/s. Run the party checks in the [root README](../../README.md) to verify saved appearances on other peers.

[Walking and sneaking](../../docs/screenshots/player-movement.mp4) use `player/locomotion.gd`. One stride covers two steps. The left foot lands at phase 0 and the right at 0.5. Pass world velocity and the floor normal to `animate_motion()` for both local and remote players. The female walk narrows the footfalls and transfers weight across the pelvis. It blends out during turns, shuffles and sprints. The ankle rolls onto the toe bones before lift-off. `shape_knees()` drives a separate corrective shape per leg after the final stance. Check both bare feet and boots when moving a joint.

Tune stance width and hip height in `player/footwork.gd`, upper-body motion in `player/one_handed_blade.gd`, hand targets in `player/weapon_mounts.gd` and attack paths in `player/weapon_arc.gd`. Check two-handed grips against the [animation comparison](../../docs/screenshots/weapon-motion.mp4). Run `tests/arsenal.gd` and `tests/weapon_contact.gd` with the headless command above.

## Source assets

The local `anatomy.npz` contains the HM08 body quads, UVs, selected adult targets, joint centres and weights adapted from [MakeHuman’s MPFB assets](https://github.com/makehumancommunity/mpfb2/tree/30c159e4632ce72a6c0c6ec9650987cf432608cc/src/mpfb/data). The base mesh credits Data Collection AB, Joel Palmius and Jonas Hauquier. See the [asset license](https://github.com/makehumancommunity/mpfb2/blob/30c159e4632ce72a6c0c6ec9650987cf432608cc/LICENSE.md) and [CC0 1.0](CC0.md). To refresh the archive with Python and NumPy, run `python3 tools/avatar/prepare_source.py /path/to/mpfb2/src/mpfb/data` using that revision.

The two face maps are crops from the [MakeHuman System Assets CC0 pack](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html). Use the 2048 × 2048 diffuse files `middleage_lightskinned_male_diffuse.png` and `young_lightskinned_female_diffuse.png`. The shader maps their 768 × 1280 face regions from pixel (1280, 416) to `male.webp` and `female.webp` respectively. Use WebP quality 96 for each crop. The other textures are generated locally. A normal rebuild needs no external files or network connection.
