# Building the sanctuary art

The game loads [finished Godot meshes and shaders](../../assets/havens/). Run the offline builder only when changing models. Use Godot 4.8, Python 3, NumPy, g++ with C++17 and OpenMP, and the Embree 4 development files.

## Rebuild from source

From the repository root, import the player rig first. Run the full build after a rig change.

```sh
godot --headless --path . --import
python3 -B tools/havens/build.py
```

For a quick fitting, run `python3 -B tools/havens/build.py --draft broom pail`. Repeat without `--draft` to bake ambient occlusion before committing. See [build.py](build.py) for all piece names.

| Change | Sources and dependencies |
| --- | --- |
| Walls, shops and ruins | [fortress.py](fortress.py), [houses.py](houses.py), [abbey.py](abbey.py) and [camp.py](camp.py) |
| Work clothes, tools and props | [clothes.py](clothes.py), [benchwork.py](benchwork.py), [handwork.py](handwork.py), [workshop.py](workshop.py) and [harvest.py](harvest.py) |
| Guard armor | After rebuilding [the fitted collection](../armor/README.md), run `python3 -B tools/havens/build.py --crowd` and `python3 -B tools/havens/build.py veteran watchman levy outrider` for the distant guards and casualties. Check the surcoat cross and scale rows on both sides of the distance change. |
| Wounded and fallen | [hospital.py](hospital.py) fits dressings. [rest.gd](rest.gd) poses the clothed rig before [fallen.py](fallen.py) bakes the casualties. |
| Graveyard and procession | [burial.py](burial.py) builds the crosses, offerings, shovel, shroud and bier. Keep the handle positions aligned with [procession.gd](../../levels/world/north_road/havens/procession.gd). |
| Crows | [birds.py](birds.py) models the body, folding wings, head and feet. Check neck and beak alignment in [crow.gd](../../levels/world/north_road/havens/crow.gd). |
| Maren | [mourning.py](mourning.py) fits her dirndl. [portrait.gd](portrait.gd) sculpts her features over [her profile](../../levels/world/north_road/havens/maren.gd). Rebuilding `mourning` also rebuilds her unique face and the distant crowd. |

The [shared mesh tools](../market/) use millimetres. Godot places models in metres. After editing a shared surface or portrait helper, rebuild the [tavern](../tavern/README.md) as well. Use `python3 -B tools/havens/build.py --crowd` to rebake just the distant residents after a change to their hair, body or armor.

## Place a worker

Use [Quarter](../../levels/world/north_road/havens/quarter.gd) to place a station or a route on a seeded plot. Positive X points toward the plot’s designated side of the road. At zero yaw a resident faces north and a building faces south. Anchor tools, collision shapes and perches to the corresponding object. Reserve a separate random stream for decoration so it cannot change the road or the cast.

The [15 original Ogg clips](../../assets/audio/havens/) were generated with OpenAI Sound. [Street sounds](../../levels/world/north_road/havens/street_sounds.gd) use the SFX bus. The fire and footsteps reuse the tavern and player sounds.

## Verify the change

See the [tour](../../README.md#the-three-sanctuaries) for the controls. Try seeds 667 and 681. Walk past workers on both sides, watch the distance transition and return after a reroll.

```sh
godot --headless --path . --fixed-fps 60 --script tests/sanctuaries.gd
godot --headless --path . --fixed-fps 60 --script tests/sanctuary_routes.gd
godot --path . --disable-render-loop --audio-driver Dummy --script tests/tavern_portrait.gd
```

The last check needs a graphics driver. For a longer clearance test, append `-- 1010` to the route command for 1,024 layouts in total.
