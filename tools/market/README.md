# Highhaven market

[Provisions](../../docs/screenshots/north-road-provisions.jpg) has a wheat emblem. Look for shears above the [Outfitter](../../docs/screenshots/north-road-outfitter.jpg). The two shops can trade sides across town seeds.

## Photograph the shopkeepers

Use Godot 4.8 with a graphics driver. This command creates a temporary character, visits each vendor, and writes six full-resolution PNGs to `build/highhaven/market/`. The [portraits](../../docs/screenshots/north-road-shopkeepers.jpg) show the two greetings side by side.

```sh
godot --path . --fixed-fps 60 --audio-driver Dummy --script tools/market/preview.gd -- --seed=667 --zone=4
```

Try seed `681` for the [market square view](../../docs/screenshots/north-road-market.jpg) with the opposite layout and different sunlight. For a playtest, run the scene directly and walk up to both counters.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=681 --zone=4
```

## Edit the assets

The game loads the checked-in [meshes and material](../../assets/market/). Rebuild only when changing the models or their rig.

| Source | Parts |
| --- | --- |
| [clothes.py](clothes.py) | Dress, apron, doublet, headwear, hand props and boots |
| [timber.py](timber.py) | Stalls, sign frames, lanterns and barrels |
| [canvas.py](canvas.py) | Awnings, pennants and drapes |
| [produce.py](produce.py) | [Fruit and breadboard](../../docs/screenshots/north-road-provisions-goods.jpg), balance, pottery and grain |
| [haberdashery.py](haberdashery.py) | Cloth, [needlework](../../docs/screenshots/north-road-outfitter-goods.jpg), helmets, mantles and shield |

Use Python 3, NumPy, Godot 4.8, a C++17 compiler (`g++`) with OpenMP and Embree 4 development files. From the repository root, import the player rig first. Run the full build after changing shared pieces such as the apple, shears or counter boards.

```sh
godot --headless --path . --import
python3 -B tools/market/build.py
godot --headless --path . --fixed-fps 60 --script tests/market.gd
```

For a quick fitting, `python3 -B tools/market/build.py --draft grocer tailor` skips ambient occlusion and overwrites just those meshes. Rebuild without `--draft` before committing.

## Keep the rig and materials aligned

- Model in millimetres, with Y up and Z facing customers. [pack.gd](pack.gd) maps named joints to the shirt skin and generates distance meshes. The outfits fit the two builds in [shopkeeper.gd](../../levels/world/north_road/shopkeeper.gd). Keep player equipment empty.
- Match the finish numbers in [mesh.py](mesh.py) and [market.gdshader](../../assets/market/market.gdshader). Vertex RGB holds dye, alpha selects a finish and UV measures metres. UV2 contains baked occlusion and a motion weight. Negative motion values encode the balance lever.
- Keep the vendor markers, road clearance and random stream stable. Check each gesture from both sides after changing sleeves or held props. Trading remains separate under RPG-94.
