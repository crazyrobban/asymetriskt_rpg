# North Road playtest

[Watch 21 seconds of gameplay](screenshots/playtest/north-road.mp4) · [Controls](../README.md#run-the-prototype) · [Task board](../TASKS.md)

The clip uses the game’s movement and interactions with the HUD hidden and the camera moved for a side view. Watch the Rogue take off again on landing, then look for the Warrior’s hand on the fence and the empty tankard hitting the floor.

| Jog, sprint and jump from 0:00 | Cross the field and vault from 0:07 |
| --- | --- |
| ![Rogue sprinting along the road](screenshots/playtest/sprint.jpg) | ![Warrior clearing a rail](screenshots/playtest/vault.jpg) |

## Start in Alder Downs

Select a character in Godot 4.8. Choose **North Road** for a fresh layout or run the following command from the project root to replay the pictured farms.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=681 --zone=2
```

Hold **M**. The left panel shows connections across the whole route. The right panel uses the terrain heights, rivers, roads and buildings from this world. Follow a **?** off the road. Discoveries stay on your map for this trip, even when you leave the area. Press **R** in solo play to roll a different world.

| Before visiting the farm | After reaching the barn |
| --- | --- |
| ![Unexplored sites and the nearest bearing](screenshots/playtest/map-barn.jpg) | ![The farm supplies marker revealed](screenshots/playtest/map-found.jpg) |

One barn starts open and one locked. Press **F** at the [lock](screenshots/playtest/lock.jpg) and again as the pointer crosses each gold band. A missed pin resets the attempt. Walk through the [open doors](screenshots/playtest/open-barn.jpg) and press **F** at the chest. Take [leather spares](screenshots/playtest/farm-supplies.jpg) with **1** or **2**. Press **Esc** so a friend can take what remains. Spares replace matching broken pieces in your travel kit. Your saved gear stays unchanged.

## Compare the three classes

- Hold **W** to jog. Press **V** to [walk without a popup](screenshots/walk-toggle.png). Press **C** to [sneak with the indicator visible](screenshots/sneaking.png). Return to a jog and hold **Shift** to lean into a sprint and spend eight stamina per second. Listen for softer steps as you cross grass, wood and water.
- Tap **Space** beside a low fence as a Warrior or [Mage](screenshots/playtest/vault-mage.jpg). Both need room above the fence and a clear landing. Try again on open ground as a Rogue. Jump on the first frame after landing to check the faster arc and recovery.
- Equip [two daggers](screenshots/playtest/paired-guard.jpg) on a Rogue. Hold block, release, then sheathe with **H**. Watch the chest and shoulders rise while the feet stay planted. A cape stirs slightly in the breeze.
- Try each [UI window scale](screenshots/playtest/settings-100.jpg) under **Settings → Display**. The original size is **125%**. The in-game HUD keeps its own sizing.

## Follow the weather to Reedford

Use `--zone=3 --weather=rain` in the command above. Compare [clear water](screenshots/playtest/river-clear.jpg) with [rain on the river](screenshots/playtest/river-rain.jpg). Lower the camera [underwater](screenshots/playtest/underwater.jpg) to hear the sound change. Listen to the current fade on the way back to camp.

| Dry road camp | The same view during rain |
| --- | --- |
| ![Dry armour and ground](screenshots/playtest/camp-clear.jpg) | ![Rain on a cape and firelight reflected in wet ground](screenshots/playtest/camp-rain.jpg) |

Step under canvas with a [lit torch](screenshots/playtest/torch.jpg). Check that your gear dries and the rain penalty clears. Use `--weather=fast` to watch [puddles](screenshots/playtest/wet-road.jpg) recede. Omit the override for slower weather. Walk uphill to see the grass blend into the distance, then through wheat and bushes to see them part and recover.

## Visit the sanctuaries

Use **Visit Tavern** and its arrows to choose a town. On the [local map](screenshots/playtest/map-highhaven.jpg), a gold door marks the inn. Approach slowly to see residents fade into view across the street. Try the roofs and awnings as a Rogue.

| Highhaven’s fountain | The well and windlass |
| --- | --- |
| ![Tiered stone basin with brass spouts](screenshots/playtest/fountain.jpg) | ![Moving water under the bucket](screenshots/playtest/well.jpg) |

Press **F** from either side of the door. It stays where you leave it. Order ale at the bar, collect it with **F** and press **G** to [drink and toss the mug](screenshots/playtest/ale.jpg) standing or seated. Repeat at [The Bell and Anvil](screenshots/playtest/street-ashwick.jpg) and [The Last Lantern](screenshots/playtest/bar-dunmourn.jpg).

| Frostgate Pass | Snow with bloom enabled |
| --- | --- |
| ![Walls, banners and gate fires](screenshots/playtest/frostgate.jpg) | ![Dark footprints in the snow](screenshots/playtest/tracks.jpg) |

## Verification

Run the [regression commands](../README.md#from-a-fresh-clone) after importing the project. For a quick check, run the movement and map tests. The extended route test passed 15,595,795 checks across 264 layouts. It covers arrivals, residents’ work and walking routes, and the path from the street to each tavern door.

```sh
godot --headless --path . --fixed-fps 60 --script tests/movement.gd
godot --headless --path . --fixed-fps 60 --script tests/survey.gd
godot --headless --path . --fixed-fps 60 --script tests/sanctuary_routes.gd -- 250
```

With a display attached, check the rendered snow tracks, roof collisions, residents, foliage, water, wet gear and fire.

```sh
godot --path . --fixed-fps 60 --script tests/playtest_world.gd
godot --path . --fixed-fps 60 --script tests/crowd_visibility.gd
godot --path . --fixed-fps 60 --script tests/vegetation.gd
godot --path . --fixed-fps 60 --script tests/river_weather.gd
godot --path . --fixed-fps 60 --script tests/firelight.gd
```

The co-op checks ran two to four Godot processes over loopback on a single Linux PC. Host migration covered a player searching a chest, a tavern visit and travel between regions. Windows and separate internet connections remain untested.

```sh
godot --headless --path . --script tests/vault_party.gd -- 3
godot --headless --path . --script tests/tavern_party.gd -- 4
godot --headless --path . --script tests/host_migration.gd -- 3 barns
```

### Frame times

These are the slowest frames after loading on Linux with Godot 4.8, an RTX 4070 SUPER, 1920 × 1080 and VSync off. The tavern test covers the street, entrance, order, drink and exit in all three towns. The road test visits seven locations twice. Only forced long-distance transfers produced frames above 33.3 ms.

| Renderer | Tavern visit | Running or turning | Transfer frames over 33.3 ms | Slowest transfer frame |
| --- | ---: | ---: | ---: | ---: |
| OpenGL Compatibility | 29.63 ms | 18.36 ms | 2 | 41.04 ms |
| Vulkan Forward+ | 7.39 ms | 16.30 ms | 3 | 41.97 ms |

Use the same seed and let the game run in real time. Repeat with `gl_compatibility` and substitute `highhaven` or `dunmourn` for `ashwick` to compare towns.

```sh
godot --path . --rendering-method forward_plus --disable-vsync --audio-driver Dummy --script tests/road_pacing.gd -- --seed=667 --full-hd
godot --path . --rendering-method forward_plus --disable-vsync --audio-driver Dummy --script tests/tavern_pacing.gd -- --seed=667 --from-street --full-hd --sanctuary=ashwick
```
