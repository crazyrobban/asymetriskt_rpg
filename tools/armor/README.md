# Fitting armor to the player

Each piece works on its own. In the inventory, hover over a piece and hold **Shift** to [preview its set](../../docs/screenshots/field-preview.png) with the current cape and weapons. The preview has its own rig. Equipping, dropping and saving still use the live loadout.

![Seven outfits before and after fitting on the same characters](../../docs/screenshots/field-lineup.jpg)

[Brigandine and Cutthroat](../../docs/screenshots/field-armor.jpg) use the same fitting process. Each pair of backpack columns holds five pieces. Robes use the chest slot and include a lining under the split skirt.

## How the fit works

Godot runs [fit_collection.gd](fit_collection.gd) when importing `player/human.glb`. [Forms](forms.gd) selects the shirt, trousers, gloves or shoes under a piece. [Tailor](tailor.gd) unwraps that surface, then interpolates the bone weights and shape changes at each point. It samples both garments at overlaps such as the boot cuff.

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
- For a new set, define stable item IDs, `SETS` and `PROFILES` in [gear.gd](../../inventory/gear.gd). Use the chest ID as the set key. Keep existing IDs when replacing a mesh. [Wardrobe](../../player/armor/wardrobe.gd) pairs these IDs with mesh names and dyes.
- Save items by name. Reserve a unique two-bit code in each slot's six-bit field, for example `3 << HEAD` and `3 << CHEST`. Use `gear.wearing(item)` or `Gear.equipped(mask, id)` to check a piece. Testing a single shared bit can select two suits. Run [equipment_codes.gd](../../tests/equipment_codes.gd) to check every pairing.
- For a larger catalog, check bag capacity, preserve the saved positions from the old grid and exercise the highest item bit in [co-op](../../tests/party.gd). [Armor tests](../../tests/armor.gd) cover upgrading older inventories, including dropped gear.
- Add a palette to [livery.gd](../../player/armor/livery.gd) and a coat and limb pattern to `CUTS` in [fit_collection.gd](fit_collection.gd). Start with [hauberk.gd](hauberk.gd) and [mail_guards.gd](mail_guards.gd) for soft armor or [cuirass.gd](cuirass.gd) and [plate_guards.gd](plate_guards.gd) for plate. [robes.gd](robes.gd) samples both trouser legs and binds each skirt panel separately.
- [Armory](../../player/armor/armory.gdshader) reads millimetres from UV, edge distances from UV2, contact shading, height and pattern variation from vertex RGB, and material and stitch flags from alpha. Keep the numbers in sync with [finish.gd](../../player/armor/finish.gd).
- Project arm guards through `cinched` so they tighten when the shirt comes off. A second fitting adjustment tucks the [robe](robes.gd) sleeves inside any equipped guards. These changes apply on top of the player’s build.
- The [brigandine](brigandine.gd) hides plates behind a riveted cover. On [half-vambraces](half_guards.gd) only the straps surround the arm. Keep the inside open and check both arms in a high guard.
- [Relic harnesses](relic_harness.gd) start with a flatter field plate. Keep enough room for the raised ribs, wings and fasteners. The [visors](relic_helm.gd) use actual openings, checked against the outermost lashes. Each [guard](relic_guards.gd) has its own dyeable facing.
- Add a rare family to `RELICS` and its five IDs to `RELIC_ITEMS` in [gear.gd](../../inventory/gear.gd). Check the odds and upgrade path in [relics.gd](../../tests/relics.gd). Use `gear.owns(item)` to check availability. The catalog also contains pieces the player has never found.
- [Nightjar](nightjar.gd) shares Cutthroat’s sleeve and face measurements. Its [cowl](nightjar_cowl.gd) and [guards](nightjar_guards.gd) use separate cutting patterns. The cross-belt and knives are baked into the doublet.
- [Cutthroat](cutthroat.gd) pairs an asymmetric jack with [cloth wraps](wraps.gd) and a [masked hood](masked_hood.gd). Keep the brow above both eyelids and the veil in front of the longest nose. The face slider tests in [armor_collection.gd](../../tests/armor_collection.gd) verify both extremes. Hide facial hair only while the face is covered.

The [wear map](../../player/armor/patina.png) holds surface slopes in RG, oxidation in B and signed scratches in A. To rebuild it, run `python3 tools/armor/patina.py` with NumPy installed. Keep mipmaps enabled and alpha-border correction disabled. The game uses the checked-in texture and needs no Python installation.

## Fit a cloak

The Back slot holds one cape. Its original finish matches the [chest piece and crest](../../docs/screenshots/field-crests.jpg). Player-selected dyes suppress the badge. Add the motif in [crests.gdshaderinc](../../player/armor/crests.gdshaderinc) and measure the depth over the shoulder blades for `EASE` in [cloth_contact.gd](../../player/armor/cloth_contact.gd). The same allowance places stowed weapons when the cape is off.

[Tailoring](../../inventory/tailoring.gd) stores a dye per item and one length per cape. The pose packet packs each slot's dye and condition into five bits. The two high bits select the cut. Treat the slot order and palette order as save and network data. Key material caches by family, lining and finish so one wearer cannot recolor another.

[ClothWeave](../../player/armor/cloth_weave.gd) cuts an 11 × 13 grid. [Cloak](../../player/cloak.gd) pins the top row after animation, solves stretch, shear and bending constraints at 60 Hz and predicts between steps. Keep the point count and row stride in [cloak.gdshader](../../player/cloak.gdshader) in sync with the grid.

Each client applies gravity, motion and [valley wind](../../levels/world/wind.gd) locally. Contact uses the animated body, skirt, hip gear and a ground plane. [BackMount](../../player/armor/back_mount.gd) fits rigid gear outside the resulting folds.

[ClothObstacles](../../player/armor/cloth_obstacles.gd) checks up to 12 nearby shapes on collision layer 1 in one query per physics pose. Use a static box for a wall, a cylinder for a tree trunk or a sphere for a boulder. Multiple shapes can share a static body. The solver skips cloth self-collision and arbitrary scenery meshes.

## Rebuild and verify

After changing a pattern, select `player/human.glb` in Godot’s FileSystem dock and click **Reimport** in the Import dock. Changes to helper scripts alone can leave a cached mesh. Keep the import settings tracked. The generated scene stays in `.godot/`.

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/fitted_armor.gd
godot --headless --path . --fixed-fps 60 --script tests/armor_collection.gd
godot --headless --path . --fixed-fps 60 --script tests/armor.gd
godot --headless --path . --fixed-fps 60 --script tests/cloak.gd
```

Add probes for new panels in [armor_collection.gd](../../tests/armor_collection.gd). Use [fitted_armor.gd](../../tests/fitted_armor.gd) for the Ranger set. Aim each ray from inside the body through the lining and shell. Set an acceptable gap in millimetres. The test follows both triangles through movement and attacks using their actual blend shapes and bone weights.

Inspect the space between probes on short and tall characters of both genders. Include mixed slots, a crouch, a high guard and a weapon on the back. [Watch the collection in motion](../../docs/screenshots/field-armor.mp4).

Run these tools with a display. The first command saves a comparison sheet to `build/armor-robes-cloak.jpg`. Substitute any key from `Gear.SETS` and omit `--cape` to see the back of the armor.

```sh
godot --path . --script tools/armor/preview.gd -- Robes --cape
godot --path . --script tools/armor/preview.gd -- Brigandine
godot --path . --script tools/armor/preview.gd -- Cutthroat --cape
godot --path . --script tools/armor/icons.gd -- Brigandine Cutthroat
godot --path . --script tools/armor/icons.gd -- --dyes Cutthroat
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/inventory_grid.gd
```

Run `godot --path . --script tools/armor/icons.gd -- --dyes` for all eight colors of every wearable. Append a set key, a piece name such as `IronHelm` or `Cape` for the three cuts. The renderer packs the eight cutouts into one 4 × 2 WebP per item. Import these after rendering.

Run `godot --path . --script tests/armor_finishes.gd` with a display. It checks every dye and wear grade on the actual character, then removes all lighting to isolate emissive surfaces and sparks. Keep a visible area of cloth, leather or trim on every dyeable item. For combat and tooltips, use `gear.protection(mask)` for a local kit or `Gear.armor_rating(mask, cloth)` for a replicated pose.

[icons.gd](icons.gd) renders selected pieces and matching crests from the equipped meshes. Pass `-- Cape` to refresh only the cloak icons or omit the arguments to render the full collection. Check the transparent edges, enable mipmaps for new PNGs and commit both the images and their `.import` files.
