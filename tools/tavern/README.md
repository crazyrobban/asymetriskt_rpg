# The Amber Hart

Walk through Highhaven on the mill side of the street or choose **Visit Tavern**. The game loads the [finished meshes and shaders](../../assets/tavern/). The Python build is only needed to edit the art.

## Rebuild the models

Use Godot 4.8, Python 3, NumPy, g++ with C++17 and OpenMP, and Embree 4 development files. From the project root, import the player rig first.

```sh
godot --headless --path . --import
python3 -B tools/tavern/build.py
```

For a quick fitting, run `python3 -B tools/tavern/build.py --draft bartender`. Rebuild without `--draft` before committing so the mesh includes baked ambient occlusion. You can list several pieces, such as `bar shelves stein`. See [build.py](build.py) for the full list.

| Source | Contents |
| --- | --- |
| [inn.py](inn.py) | Timber framing, signs, floorboards, shutters, rugs, fireplace and rafters |
| [taproom.py](taproom.py) | Counter, furniture, table settings, glassware and chandelier |
| [dress.py](dress.py) | Astrid’s dirndl, gathered neckline, jewelry and apron fitted to the human rig |
| [portrait.gd](portrait.gd) | Astrid’s face sculpt, cheek mark, dimples and asymmetric smile |
| [craft.py](craft.py) | Carving, embroidery, emblems, metal fittings and candle shapes |
| [pack.gd](pack.gd) | Godot array meshes, skin binding and levels of detail |

The [sanctuary models](../havens/README.md) share the surface exporter and portrait baker. Rebuild both model sets after editing these helpers.

The sources use millimetres. [Shared tools](../market/) build the mesh arrays and trace occlusion. The material uses UV for grain and fabric, UV2.x for occlusion and UV2.y for signed cloth weights. Keep the finish numbers in sync with [finish.gdshaderinc](../../assets/tavern/finish.gdshaderinc).

Astrid uses her own `astrid.res` face mesh. The `bartender` build also bakes the static features in [her profile](../../levels/world/tavern/astrid.gd) and keeps four live morphs for smiling and blinking. Rebuild this pair after changing the profile or the underlying human rig.

## Check a change

[inn.gd](../../levels/world/tavern/inn.gd) places the room, collisions and furniture in metres. Local +Z points toward the road. Move the corresponding light, contact shadow and collision surface when changing prop positions. Test both sides of the street with seeds `667` and `669`.

[Soundscape](../../levels/world/tavern/soundscape.gd) routes spatial cues to the SFX bus. The [seven Ogg clips](../../assets/audio/tavern/) use original ambience and Foley generated with OpenAI Sound. Only the fire and room murmur loop.

See the [playtest and commands](../../README.md#the-amber-hart).
