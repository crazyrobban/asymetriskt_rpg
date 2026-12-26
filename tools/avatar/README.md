# Shared player model

The game uses the checked-in `player/human.glb`. Blender is only needed to change the mesh. Run from the repository root with Blender 5.3 and Godot 4.8.

```sh
blender --background --factory-startup -noaudio --python-exit-code 1 --python tools/avatar/build.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/appearance.gd
godot --headless --path . --fixed-fps 60 --script tests/inventory.gd
godot --headless --path . --fixed-fps 60 --script tests/cloak.gd
```

The generator builds one skeleton, skin weights, material slots and shape keys in metres. Regenerating replaces the GLB. Keep changes in the generator. The player and preview use the same material overrides and geometry. The combat practice raider still uses the original hooded model.

- Define class presets, limits, colors and stable style names in `characters/appearance.gd`. Preserve existing IDs and append palette entries to keep saves compatible.
- Add a hairstyle or beard as a named mesh weighted to the Head bone. Add its exact name to the matching options list. The editor builds the menu from that list.
- For a new proportion, add a shape key in `build.py`, its lowercase key and default in the appearance schema, then add it to a page in `characters/customizer.gd`. A slider value of 100 applies the full shape.
- Keep bone and material names aligned with `player/human.gd`. That script applies per-player colors and drives bones from `player/class_model.gd`. New clothing should share the skeleton and relevant body shape keys.

## Faces and hands

`face.py` generates the face, including the eyelids. Each shape starts from the basis with `from_mix=False`. Preserve the front projection in `build.py` when editing the head. The complexion shader uses those coordinates to keep freckles, scars and warmth attached to the skin. The hands and gloves share independent relaxation shapes for the left and right grips.

In **Characters**, rotate a preview with all face sliders at their extremes. Check the nose and lips in profile and the brow line under each hairstyle. The appearance test checks combined mesh bounds, eye reopening, saved settings and hand closure.

## Combat poses

Set the lead foot, stance width and hip height in `player/footwork.gd`. The upper body and weight transfer are in `player/one_handed_blade.gd`. Adjust hand targets in `player/weapon_mounts.gd` and attack paths in `player/weapon_arc.gd`. Keep the two hand positions on the same shaft when editing a long weapon.

The `Focus` and `Blink` shapes are driven at runtime. Keep them independent of saved sliders. Run `tests/arsenal.gd` and `tests/weapon_contact.gd` with the headless command above after changing a pose. Check the [animation comparison](../../docs/screenshots/weapon-motion.mp4) against the new movements.

## Clothing

`fitted()` generates matching skin and clothing sections from the same rings, bone weights and shape keys. Adjust the extra radius per ring to change the fit. Register the covered section in `inventory/gear.gd` so equipping hides it. Preserve item names in saves and bit values in multiplayer. Keep the SVG icons in item order.

The hat swaps tall hairstyles for the tucked mesh. Check each item individually as well as the full outfit.

The cape mesh contains the shoulder mantle and clasp. Equipping it adds a simulated panel. Tune the shoulder pins, body clearance and motion in `player/cloak.gd`. Keep the 7 × 9 grid in sync with the point array and cell indices in `player/cloak.gdshader`, which draws the folds and trim. Check the seam at both height extremes after changing the mantle.

Check both ends of each slider in the rotating preview. Test crouching and punching in-game, then run the party tests in the root README.
