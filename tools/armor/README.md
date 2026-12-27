# Fitting armor to the player

[Ranger leather](../../docs/screenshots/ranger-armor.jpg) is the reference for a five-piece set. Each slot works alone. A character can wear leather gloves with plate armor, or swap the helmet for the cosmetic hood.

![A Warrior and Rogue wearing the original and fitted sets under the same lighting](../../docs/screenshots/ranger-comparison.jpg)

## How the fit works

Godot runs [fit_avatar.gd](fit_avatar.gd) when importing `player/human.glb`. [Forms](forms.gd) selects the shirt, trousers, gloves or shoes under a piece. [Tailor](tailor.gd) unwraps that surface, then interpolates the bone weights and shape changes at each point. It samples both garments at overlaps such as the boot cuff.

[Pattern](pattern.gd) builds one skinned mesh per piece, including its hardware. It bakes normals for each shape and joins normals across wrapped seams. The game shares these meshes. [Human.apply](../../player/human.gd) drives class width, height, gender, build and chest size. [Wardrobe](../../player/armor/wardrobe.gd) applies the lining material and copies joint corrections during movement.

## Cut a piece

Start with [jerkin.gd](jerkin.gd) for the torso or [guards.gd](guards.gd) for paired limbs. Use millimetres on the 180 cm bind pose. On the chest, X measures distance around the body from centre front, Y measures height above the ground and Z gives clearance above the lining.

For example, preload `pattern.gd` as `Pattern` in the import script and add this belt inside `_post_import` after creating `forms`.

```gdscript
var belt := Pattern.new()
belt.use(forms.chest())
belt.band(1080, 35, 16, Pattern.HIDE | Pattern.SEWN, 48)
belt.buckle(Vector3(0, 1080, 20), Vector2(63, 31), 5)
belt.bake(rig, "ScoutBelt")
```

- Use `panel` for custom outlines, `band` for a closed loop and `patch`, `line` or `stud` for details. Keep the same shape keys across all forms in one piece.
- Add clearance for raised decorations. Leave flexible cloth at the elbow and behind the knee. Mirror limbs with side values `-1` and `1`.
- Use [headpiece.gd](headpiece.gd) for headwear and [mantle.gd](mantle.gd) for the cloak attachment. The mantle and the simulated cloth share [pin positions](../../player/armor/cloak_cut.gd).
- Register the item bit, unique mesh name and lining type in `Wardrobe.LAYERS`. To upgrade a set, keep its existing IDs in [gear.gd](../../inventory/gear.gd). For a new set, also define `ITEMS`, `SETS` and `PROFILES`. A belt belongs to the chest or pants slot.
- [Saddlery](../../player/armor/saddlery.gdshader) reads pattern coordinates from UV, edge distances from UV2 and the material and stitch flags from vertex alpha. Keep style numbers in sync with `pattern.gd`.

## Rebuild and verify

After changing a pattern, select `player/human.glb` in Godot’s FileSystem dock and click **Reimport** in the Import dock. Changes to helper scripts alone can leave a cached mesh. Keep the import settings tracked. The generated scene stays in `.godot/`.

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/fitted_armor.gd
godot --headless --path . --fixed-fps 60 --script tests/armor.gd
godot --headless --path . --fixed-fps 60 --script tests/cloak.gd
```

Add probes for new panels in [fitted_armor.gd](../../tests/fitted_armor.gd). Aim each ray from inside the body through the lining and shell. Set its acceptable gap in millimetres. The test follows both triangles through movement and attacks using their actual blend shapes and bone weights.

Inspect the space between probes on short and tall characters of both genders. Include mixed slots, a crouch, a high guard and a weapon on the back. [Watch the reference in motion](../../docs/screenshots/ranger-armor.mp4).

For a side-by-side [fit sheet](../../docs/screenshots/ranger-fit.jpg), run `godot --path . --script tools/armor/preview.gd -- Shirt` with a display. The tool saves `build/armor-shirt.jpg`. Substitute another key from `Gear.SETS`, such as `IronScale`, to compare the same bodies and poses with the camera fixed.

To refresh the leather icons, run `godot --path . --script tools/armor/icons.gd` with a display, then import again. For a new set, adjust `VIEWS`, the output directory and the icon lookup in [board.gd](../../inventory/board.gd).
