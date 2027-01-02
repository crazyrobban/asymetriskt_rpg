# North Road playtest

[Watch 21 seconds of gameplay](screenshots/playtest/north-road.mp4) · [Controls](../README.md#run-the-prototype) · [Task board](../TASKS.md)

The clip uses the game’s movement and interactions with the HUD hidden and the camera moved for a side view. Watch the Rogue take off again on landing, then look for the Warrior’s hand on the fence and the empty tankard hitting the floor.

| Jog, sprint and jump from 0:00 | Cross the field and vault from 0:07 |
| --- | --- |
| ![Rogue sprinting along the road](screenshots/playtest/sprint.jpg) | ![Warrior clearing a rail](screenshots/playtest/vault.jpg) |

## Wilderness and combat

[Watch an 11-second Godot capture](screenshots/road-encounters/wolf-patrol.mp4). The opening follows a wild wolf on its own route. The fight uses a clear stretch of road, a wounded wolf and a side camera to show the flank, blocked pounce, sword counter and fall. The clip is silent.

| Goldfields patrol | Personal debug chest |
| --- | --- |
| ![A wolf turning on a grassy slope](screenshots/road-encounters/hillside-patrol.jpg) | ![Backpack and stock tabs](screenshots/road-encounters/debug-chest.jpg) |

1. Press **F** beside the [starting chest](screenshots/road-encounters/trailhead.jpg). Use **In bag** to free space, then take a dagger and a greataxe. Open **I** to compare costs. Attack at low stamina and check that a rejected swing spends nothing.
2. Run the same route twice, using **H** to sheathe between runs. Drawn weapons slow both running speeds by 10%. A ten-second sprint on level ground costs 84 stamina drawn and 80 sheathed.
3. In Combat Practice, equip a sword, sweep with **Q**, then press **S + left click** while the raider is down. Check for a pool during Bleed. Turn Gore off and confirm damage continues without blood.
4. On seed 681, head north through the Goldfields. About 130 m before the first pass, look 71 m west of the road. Follow the grass and shrubs up the hill. Approach the patrolling wolf from the front and back. Expect detection at 17.2 m ahead and 8.6 m behind, or half as far while sneaking.

## Wolves and rain

[Watch the 12-second Godot capture](screenshots/road-encounters/wolves-and-rain.mp4). The camera moves in for the sleeping wolf, the blocked leap, the change in skin sheen and steam rising from the crystal. The clip is silent. To repeat the encounter, start in the Goldfields.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=681 --zone=1
```

| Sleeping on the hillside | Pouncing at a raised guard |
| --- | --- |
| ![A sleeping wolf with its head by its paws](screenshots/road-encounters/sleeping-wolf.jpg) | ![A wolf leaping at a blocking Mage](screenshots/road-encounters/wolf-pounce.jpg) |

1. Follow the road north for about 175 m. Search the hillside about 72 m to the left. Press **C** and sneak past the sleeping wolf. Walk or run back within four metres to wake it.
2. Leave a few metres between you and the wolf. Sidestep when **Pounce** appears. On its next leap, hold **right mouse**. Check the one-metre shove on open ground, then block with your back to a tree.
3. Lead it more than 21 m from its den. Keep a friend nearby while you escape. The wolf should switch targets. Once both players are over 15 m away, it should head home. Repeat with a camp guard in Reedford.
4. Defeat the wolf. Check for **25 XP** on each character. Leave the area and return, then reload the character. The reward should appear only once.

| First drops | After four seconds of heavy rain | Firebolt Staff |
| --- | --- | --- |
| ![Dry skin as the shower begins](screenshots/road-encounters/mage-dry.jpg) | ![Droplets catching light on the forehead and nose](screenshots/road-encounters/mage-wet.jpg) | ![Steam rising from the orange crystal](screenshots/road-encounters/staff-steam.jpg) |

In rain, compare a bare head with a visible Ranger hood. Hide the hood in **I** to expose the face. Draw the orange staff with **H** and look for short puffs of steam. Step under cover. New puffs should stop immediately and the sheen should fade over about 12 seconds.

## Roadside encounters

[Watch the 13.5-second playtest](screenshots/road-encounters/roadside-encounters.mp4). The close-ups use a separate camera. Both fights use the normal view and controls.

| A wolf in the Goldfields | Bandits in Reedford |
| --- | --- |
| ![A dire wolf waiting in the grass](screenshots/road-encounters/wolf.jpg) | ![Two swordsmen and a hooded archer beside the fire](screenshots/road-encounters/bandits.jpg) |

1. On seed 681, continue north past the [sleeping wolf](#wolves-and-rain). Look to the left about 130 m before the next pass. Sneak to about 11 m in front of the awake wolf, then stand up. Press **Tab** to lock on.
2. Visit Reedford on the same seed. The [first camp](screenshots/road-encounters/empty-camp.jpg) is empty. The second has a single guard.
3. Try the command below. The second fire has two swordsmen and a bowman. In a co-op camp fight, have one player fall back while another steps in. Look for [the current target and attack hint](screenshots/road-encounters/reedford.jpg) below the seed. Return after a trip to town and check that defeated guards stay down.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=33 --zone=3
```

## Fire in the Goldfields

[Watch the 21-second fire test](screenshots/wildfire/firebolt-field.mp4). The opening uses normal gameplay. The camera moves closer for the field, bush and tree shots. The later burn stages use an accelerated world clock. The clip is silent.

| Aim above the fence | Watch the field burn | Inspect the bare branches |
| --- | --- | --- |
| ![Mage casting from outside the field](screenshots/wildfire/road-shot.jpg) | ![Fire spreading through the wheat](screenshots/wildfire/wheat-spread.jpg) | ![Charred tree beside green trees](screenshots/wildfire/oak-after.jpg) |

1. Select a Mage. Equip the [orange Firebolt Staff](screenshots/wildfire/firebolt-gear.jpg) in **I**. Check **B** for the [cost and range](screenshots/wildfire/firebolt-book.jpg).
2. In Combat Practice, lock onto a raider with **Tab** and click once. Watch for one hit and a 15-point mana drop. Wait two seconds for recovery to begin.
3. On the North Road, aim at a fence rail, then just above it at the wheat. Check that the first shot stops. Walk into the flames, wait for [**Enflamed**](screenshots/wildfire/enflamed.jpg) and step away. You can still steer. Wading puts you out.
4. Look for [bare twigs](screenshots/wildfire/brush-after.jpg) and a [burning crown](screenshots/wildfire/oak-crown.jpg). Travel far enough to unload the field, then return. The stubble should still be there.
5. On seed 681, fire into each of the first five plots during clear weather. Wheat, barley and flax all burn. Run with `--weather=fast` to see a front move in. Wait under cover and watch the exposed rows go out. Try another shot during the shower and a third on unburned stalks once it clears.
6. [Watch the oak burn and cool](screenshots/road-encounters/smouldering-oak.mp4). Compare the bare branches to the tree behind them. The world clock skips ahead, then returns to normal speed two minutes after burnout. The smoke has no light, sound or contact damage.
7. In co-op, have a guest Mage fire while the host visits another town. Check the same field on return. Only players who touched fire should lose health.

## Crossing in a storm

[Watch the bridge in rain](screenshots/wildfire/bridge-storm.mp4). The eight-second clip uses Compatibility with the HUD hidden. Compare the wood grain on [a dry day](screenshots/wildfire/bridge-deck-clear.jpg) with the [wet deck](screenshots/wildfire/bridge-deck-rain.jpg) and [stone caps](screenshots/wildfire/bridge-stone-rain.jpg). Watch for shorter drops further away, wind gusts, small sprays and rings on the planks.

Try seed 681 in zone 3 with `--weather=fast`. Stand beside a lamp post as the sky clears. The last drops should stop while the bridge is still wet, then the wood should lighten. Go under the gate in zone 4 and check that the sprays stay outside with the rain.

## Second playtest

[Watch the 19-second preview](screenshots/playtest/second-pass.mp4). This silent clip uses the game’s Forward+ renderer with a moving camera and the HUD hidden. It shows the torch, staff, sheltered market, church interior, dripping boots and cairn flag on seed 681.

Open [the game menu](screenshots/playtest/game-menu.jpg) with **Esc**. Select [Settings → Display](screenshots/playtest/settings-100.jpg) and apply a new **In-game UI scale**. Check the compass, health bars, hotbar, map and inventory. The title menu and Settings keep their original size.

| Highhaven at 50% | The original 125% |
| --- | --- |
| ![Small HUD anchored to the screen edges](screenshots/playtest/hud-50.jpg) | ![Full-size HUD with the same view](screenshots/playtest/hud-125.jpg) |

Invite up to three friends. From the [host’s lobby](screenshots/playtest/lobby.jpg), choose **Combat Practice** to fight the shared raider or **The North Road** for a fresh journey. Check that the seed matches for everyone. Opening Settings pauses solo play. In co-op, your friends can keep moving.

| Mage with the staff drawn | Cairn on the mountain road |
| --- | --- |
| ![Separated hands and low ferrule](screenshots/playtest/staff.jpg) | ![Gilded red swallowtail on a brass-capped pole](screenshots/playtest/pennant.jpg) |

### Try the weather

Start in Highhaven during a storm.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=681 --zone=4 --weather=rain
```

Walk under the gate, then under the [market awning](screenshots/playtest/awning.jpg). Listen for muffled rain and look for dry stone under cover. Compare the sheltered shopkeeper with a passing villager. Enable bloom and look down the road through the fog. Nearby lamps should glow without distant white discs.

| Under the gate | Out in the rain |
| --- | --- |
| ![Rain continues outside the dry passage](screenshots/playtest/rain-gate.jpg) | ![A resident in wet clothing in the market](screenshots/playtest/rain-resident.jpg) |

Repeat with `--zone=3 --weather=clear`. Cross the river beside the bridge and stand on the bank. Watch the waterline on your boots and trousers, then wait about 12 seconds for the last drops. Compare with a dry crossing over the bridge.

| After wading | After drying |
| --- | --- |
| ![Wet leather and falling drops](screenshots/playtest/wading.jpg) | ![Dry leather on the same boots](screenshots/playtest/boots-dry.jpg) |

Approach the [fountain](../assets/audio/road/water_fountain.ogg) in Highhaven’s square. Stop beside a roadside or refugee camp and listen for [crackling logs](../assets/audio/tavern/hearth.ogg). The same recording plays by the tavern hearth. Walk away or mute **Sound effects** to check the falloff. The supplied campfire and fountain recordings use mono Vorbis with a short crossfade across each loop.

Listen to the [rain](../assets/audio/road/rain.ogg) and [river](../assets/audio/road/river.ogg) loops. The recordings use crossfades at the loop points, with a steady section of the longer rain track. Take an ale with **F** and press **G**. Each drink should play the [gulp](../assets/audio/tavern/glugg.ogg) once as the mug tips. Adjust all three with **Sound effects**.

### Walk into a church

Look up from just outside [Highhaven’s arch](screenshots/wildfire/church-arch.jpg). Move sideways and check the joint between the keystone and the vaulted ceiling. Walk down the aisle and turn toward the [stained glass](screenshots/wildfire/church-glass.jpg) to check all 16 panes.

Walk straight through the open doors in Highhaven, Ashwick and [Dunmourn](screenshots/playtest/dunmourn-nave.jpg). Follow the runner between the pews to the altar. Turn around and walk out. Seeds 667 and 669 put the buildings on opposite sides of the street.

| Ashwick entrance | Highhaven interior |
| --- | --- |
| ![Open doors beneath the priory arch](screenshots/playtest/ashwick-porch.jpg) | ![Pews, candles and a rose window above the altar](screenshots/playtest/highhaven-nave.jpg) |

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

- Hold **W** to jog. Press **V** to [walk without a popup](screenshots/walk-toggle.png). Press **C** to [sneak with the indicator visible](screenshots/sneaking.png). Return to a jog and hold **Shift** to lean into a sprint and spend eight stamina per second with your weapon sheathed. Listen for softer steps as you cross grass, wood and water.
- Tap **Space** beside a low fence as a Warrior or [Mage](screenshots/playtest/vault-mage.jpg). Both need room above the fence and a clear landing. Try again on open ground as a Rogue. Jump from a standstill and press **W + Shift** in midair. You should land in place. Sprint into the next jump and release the keys. The arc should carry you forward. Each takeoff costs 30 stamina.
- Select **Ponytail** and use **Tailor** to choose a long cape. [Watch the rear and side views](screenshots/wildfire/cloak-and-ponytail.mp4) during a walk, jog, sprint and jump. The hem should lift over the boots. Compare [the old and new motion](screenshots/road-encounters/rogue-ponytail.mp4) on a Rogue. The tie stays in place as the tail swings with the stride, lifts on descent and settles after landing.
- Equip [two daggers](screenshots/playtest/paired-guard.jpg) on a Rogue. Hold block, release, then sheathe with **H**. Watch the chest and shoulders rise while the feet stay planted. A cape stirs slightly in the breeze.
- Try both the compact and standard HUD at each [in-game UI scale](#second-playtest).

## Follow the weather to Reedford

Use `--zone=3 --weather=rain` in the command above. Compare [clear water](screenshots/playtest/river-clear.jpg) with [rain on the river](screenshots/playtest/river-rain.jpg). Lower the camera [underwater](screenshots/playtest/underwater.jpg) to hear the sound change. Listen to the current fade on the way back to camp.

| Dry road camp | The same view during rain |
| --- | --- |
| ![Dry armour and ground](screenshots/playtest/camp-clear.jpg) | ![Rain on a cape and firelight reflected in wet ground](screenshots/playtest/camp-rain.jpg) |

At the empty camp, step under canvas with a [lit torch](screenshots/playtest/torch.jpg). Check that your gear dries and the rain penalty clears. Use `--weather=fast` to watch [puddles](screenshots/playtest/wet-road.jpg) recede. Omit the override for slower weather. Walk uphill to see the grass blend into the distance, then through wheat and bushes to see them part and recover.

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
godot --headless --path . --fixed-fps 60 --script tests/road_encounters.gd
godot --headless --path . --fixed-fps 60 --script tests/wolf_hunt.gd
godot --headless --path . --fixed-fps 60 --script tests/wolf_ragdoll.gd
godot --headless --path . --fixed-fps 60 --script tests/combat_stamina.gd
godot --headless --path . --fixed-fps 60 --script tests/bleeding.gd
godot --headless --path . --fixed-fps 60 --script tests/farm_edges.gd
godot --headless --path . --fixed-fps 60 --script tests/debug_chest.gd
godot --headless --path . --script tests/debug_chest_party.gd -- 2
godot --headless --path . --fixed-fps 60 --script tests/rain_exposure.gd
godot --headless --path . --script tests/pursuit_party.gd -- 2
godot --headless --path . --fixed-fps 60 --script tests/hair_motion.gd
godot --headless --path . --fixed-fps 60 --script tests/ui_scale.gd
godot --headless --path . --fixed-fps 60 --script tests/churches.gd
godot --headless --path . --fixed-fps 60 --script tests/sanctuary_routes.gd -- 250
```

With a display attached, check the rendered snow tracks, roof collisions, residents, foliage, water, wet gear and fire.

```sh
godot --path . --fixed-fps 60 --script tests/playtest_world.gd
godot --path . --fixed-fps 60 --script tests/crowd_visibility.gd
godot --path . --fixed-fps 60 --script tests/vegetation.gd
godot --path . --fixed-fps 60 --script tests/river_weather.gd
godot --path . --fixed-fps 60 --script tests/firelight.gd
godot --path . --fixed-fps 60 --script tests/rain_street.gd
godot --path . --fixed-fps 60 --script tests/fire_weather.gd
godot --path . --rendering-method forward_plus --script tests/world_effects.gd
```

To measure the rain pass, run `godot --path . --disable-vsync --audio-driver Dummy --rendering-method forward_plus --script tests/road_pacing.gd -- --seed=667 --full-hd --weather=rain`. On an RTX 4070 SUPER at 1080p, 95% of the 25,856 running and turning frames took at most 3.52 ms. The longest took 9.43 ms. During separate instant transfers between distant regions, four frames exceeded 33 ms and the slowest took 41.43 ms.

The co-op checks ran two to four Godot processes over loopback on a single Linux PC. Host migration covered a player searching a chest, a tavern visit and travel between regions. Windows and separate internet connections remain untested.

```sh
godot --headless --path . --script tests/vault_party.gd -- 3
godot --headless --path . --script tests/north_road_party.gd -- 4
godot --headless --path . --script tests/weather_party.gd -- 4
godot --headless --path . --script tests/tavern_party.gd -- 4
godot --headless --path . --script tests/host_migration.gd -- 3 barns
godot --headless --path . --script tests/encounter_party.gd -- 4
godot --headless --path . --script tests/camp_party.gd -- 4
godot --headless --path . --script tests/host_migration.gd -- 3 encounters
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
