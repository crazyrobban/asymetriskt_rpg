# Weapon models

The flanged mace in `mace.blend` uses the sword's grip origin. Its eight flanges span 0.546–0.750 m along Blender +Z. Open the source in Blender, edit the joined mesh, and export with the same command below using `mace.blend`.

The dagger in `dagger.blend` uses the same grip with a 0.492 m tip. The helmet in `helm.blend` is centred on the raider's head and the breastplate in `cuirass.blend` uses the torso pivot. All four models were built in Blender 5.3.1. The source and export names match.

## Arming sword

Edit `sword.blend` in Blender 5.3. Keep the centre of the grip at the origin with the tip 0.962 m along Blender +Z (Godot +Y) and the guard across X. The sword uses a single rigid mesh. The player rig fits the grip to the right palm after applying each pose and removes character scaling.

From the repository root, export the model and verify its grip on all three classes.

```sh
blender --background tools/weapons/sword.blend -noaudio --python-exit-code 1 --python tools/weapons/export.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/inventory.gd
```

Commit the Blender source and `assets/weapons/sword.glb` together. Press **I** in a level, equip **Arming sword** and rotate the preview to inspect the grip with and without gloves.

## Starter kit grip references

The Blender models use metres. Each origin marks the primary grip, with the striking end pointing along Godot +Y. Re-export any source with the command above, replacing the filename. The axe edges point along local +X. The shield face points down local −Z.

| Model | Grip and clearance |
| --- | --- |
| Axe | One fist on the lower wrap. The bearded edge extends 0.26 m from the haft. |
| Greatsword | Second fist 0.21 m below the first. The tip is 1.57 m from the primary grip. |
| Greataxe | Hands 0.38 m apart on the long wrapped section, below the double head. |
| Metal heater shield (`shield.blend`) | The left fist closes around a vertical handle behind the plate. |
| Wooden round shield (`round_shield.blend`) | The 0.61 m oak disk uses the same grip, with the iron boss facing local −Z in Godot. |
| Staff | The ferrule ends 0.812 m below the grip and the crystal extends 1.161 m above it. |
| Dagger | Both hands use instances of the original dagger mesh, with mirrored palm offsets. |

Run `godot --headless --path . --fixed-fps 60 --script tests/inventory.gd` to check the grips at both ends of the character size range.

## Condition and icons

Keep the item IDs, material names and grip coordinates stable. [The import script](finish_import.gd) collects the material swatches into one surface and [cuts the edges](edge_wear.gd) in millimetres. Each instance selects a [finish](../../player/weapon_finish.gdshader) and a weight for the `Wear` blend shape. Both daggers share the mesh. Their condition and blood overlays are independent.

When changing the importer, select the nine weapon and shield GLBs in Godot and choose **Reimport**. Leave the helm and cuirass alone. If adding a material, map its Blender name in `STOCK` and keep the material and model indices aligned with the shader. Extend `CUTS` only along the striking edge or rim.

Regenerate the [icon sheet](../../assets/inventory/weapons.webp) from the project root using a display. The rows follow `Tailoring` grade IDs and the columns follow `Tile.WEAPON_ICONS`.

```sh
godot --path . --audio-driver Dummy --script tools/weapons/icons.gd
godot --headless --path . --import
godot --path . --audio-driver Dummy --script tests/weapon_finishes.gd
```

[Compare the finishes](../../docs/screenshots/weapon-condition/armory.jpg) and verify the [damage and repair rules](../../README.md#weapon-condition-and-damage) before committing.
