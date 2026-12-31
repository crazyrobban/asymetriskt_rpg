# North Road and Explore Valley

[Watch the 44-second tour](screenshots/environment/landscape.mp4) · [Compare the screenshots](#seed-681) · [Repeat the comparison](#repeat-the-comparison)

## Things to try

- Start **North Road** in Goldfields. Turn toward the sun over the grain. Follow the wheel tracks past the barns and across the lantern bridge at Reedford. Look for leaded windows, flower boxes and produce stalls in Highhaven.
- Head west at the first fork for the flowers and butterflies of Briar Glen. Cross the higher ground on Ember Ridge, or follow the main road into the forest. The pass north of Thornwood has blowing snow and tracks that follow the slope.
- In **Explore Valley**, step off the road and walk into the river beside a bridge. Watch where each foot touches the water. Return to the deck and walk back. The ripples should die away.

In solo play, **R** resets the route, footprints and water effects with a new seed. Pass `--seed=681` to replay the light and layout used here. In co-op, choose a sanctuary in the lobby and walk out onto the road. Each player [streams nearby terrain](streaming.md) independently.

The [destination screen](screenshots/environment/departure.jpg) covers initial generation and the first character and camera update. Walk through a pass in either direction without seeing it again.

## Performance

For current travel measurements across all seven passes, see [RPG-91 round trips](streaming.md#measured-round-trips). The stationary results below are from RPG-112.

On High, the mean of the 12 view medians fell **14.5%**, from **4.85 to 4.15 ms**. Highhaven market saved 1.68 ms and Thornwood trail saved 1.63 ms. Goldfields, Briar Glen and Ember Ridge cost 0.06–0.09 ms more. The other nine views improved.

The benchmark compares [merged RPG-110](https://github.com/crazyrobban/asymetriskt_rpg/commit/3d77b00e9829ab03820ed3bf125dcb843bbedf63) with [RPG-112](https://github.com/crazyrobban/asymetriskt_rpg/commit/a53047fdb52f70164d76e077db3c30252431e67d) on Linux with Godot 4.8 Compatibility, an i9-11900K and a GeForce RTX 4070 SUPER. Both ran in a 1920 × 1080 virtual desktop at native resolution, with VSync off, 4× MSAA, a temporary Rogue and the compact HUD.

Each view had 36 warmup frames and 120 timed frames per run. Simulation advanced at 60 ticks per second. The timer measured wall time between game frames, for 25,920 timed frames in total. For each column we took the median of three runs per view and averaged the twelve views equally. P95 is the frame time that 95% of samples met or beat. Draws and primitives include shadows and active river reflections. Results vary with the hardware, seed and camera.

**Before → after** · [Download the 216 stationary results](benchmarks/environment.csv)

| Setting | Median ms | P95 ms | Draw calls | Primitives |
| --- | ---: | ---: | ---: | ---: |
| High | 4.85 → 4.15 | 5.48 → 4.67 | 561 → 505 | 1,941k → 883k |
| Low | 4.45 → 3.92 | 5.02 → 4.37 | 424 → 383 | 1,669k → 722k |
| Grass and shadows off | 3.50 → 3.16 | 3.77 → 3.53 | 323 → 296 | 1,017k → 513k |

**High by location**

| View | Median ms | P95 ms | Draw calls | Primitives |
| --- | ---: | ---: | ---: | ---: |
| Goldfields | 3.59 → 3.68 | 3.91 → 4.01 | 362 → 368 | 1,159k → 566k |
| Alder Downs | 4.33 → 3.60 | 4.54 → 3.85 | 789 → 526 | 2,825k → 1,134k |
| Reedford bridge | 4.50 → 4.23 | 4.81 → 4.48 | 820 → 691 | 2,228k → 1,157k |
| Highhaven market | 6.82 → 5.14 | 8.27 → 5.64 | 573 → 578 | 1,313k → 1,280k |
| Thornwood river | 5.98 → 4.98 | 6.27 → 5.28 | 737 → 716 | 2,004k → 1,213k |
| Frostgate Pass | 3.02 → 3.00 | 3.25 → 3.20 | 254 → 256 | 751k → 486k |
| Thornwood trail | 5.85 → 4.22 | 6.13 → 4.43 | 630 → 408 | 1,335k → 604k |
| Briar Glen | 3.65 → 3.71 | 3.90 → 3.97 | 371 → 378 | 1,392k → 588k |
| Ember Ridge | 3.37 → 3.43 | 3.64 → 3.64 | 456 → 468 | 1,273k → 791k |
| Valley approach | 5.72 → 4.51 | 7.13 → 5.74 | 646 → 628 | 3,077k → 1,161k |
| Valley river | 4.61 → 3.93 | 5.59 → 4.36 | 473 → 469 | 2,472k → 755k |
| Valley farmland | 6.74 → 5.35 | 8.35 → 7.46 | 622 → 579 | 3,459k → 859k |

The largest median video memory reading across the High views rose from 578.3 to 585.1 MiB on North Road and from 400.5 to 405.8 MiB in the valley. The median time to create the scene changed from 2.93 to 2.84 seconds for North Road and from 0.74 to 0.79 seconds for Explore Valley. A first launch with a cold shader cache can take longer. These measurements exclude the menu and the subsequent [arrival transition](https://github.com/crazyrobban/asymetriskt_rpg/commit/7b3835941ce5f6f889998633f0238a88fd17923a).

### Sprinting on High

A second comparison exercised the character controller, cloak, footsteps and moving camera. Each run covered about 38 metres in 360 simulation frames. On the [playtest revision](https://github.com/crazyrobban/asymetriskt_rpg/commit/7b3835941ce5f6f889998633f0238a88fd17923a), the mean of the six route medians fell **11.6%**. The market’s P95 improved by 0.68 ms even though its median rose 0.05 ms. As above, each route used three runs per revision. [Download the 36 route results](benchmarks/movement.csv).

| Sprint | Median ms | P95 ms | Draw calls | Primitives |
| --- | ---: | ---: | ---: | ---: |
| Goldfields | 3.48 → 3.55 | 3.92 → 3.97 | 354 → 364 | 1,069k → 566k |
| Reedford bridge | 4.50 → 4.15 | 4.93 → 4.59 | 762 → 657 | 2,200k → 1,027k |
| Highhaven market | 3.44 → 3.49 | 5.50 → 4.82 | 488 → 495 | 933k → 782k |
| Frostgate Pass | 3.00 → 2.95 | 3.44 → 3.39 | 251 → 252 | 730k → 466k |
| Thornwood trail | 5.89 → 4.15 | 6.37 → 4.57 | 654 → 422 | 1,440k → 639k |
| Valley bridge | 5.34 → 4.38 | 7.15 → 5.67 | 632 → 621 | 2,832k → 1,179k |
| **Mean** | 4.28 → 3.78 | 5.22 → 4.50 | 524 → 469 | 1,534k → 777k |

## Verification

The 50 automated regressions passed, including the two-, three- and four-player runs. The graphics checks read back the terrain joins, contact textures, wind phases and placements. The packaged Linux game and the Windows build under Wine both reached the two destinations, accepted movement, rerolled the layout and returned to the menu. A native Windows run remains unverified.

In a separate test, each map loaded 16 times with alternating seeds and detail settings. All eight returns to seed 681 per map had identical node counts, graphics settings connections and reported video memory. Unloading the scene released the connections. Each load exercised 59 successive footprints and splashes to check the pool limits.

## How rendering stays bounded

- Each road section uses four indexed terrain meshes. Adjacent sections share the same edge heights and normals. A single-channel texture records soft shade at the bases of trees, rocks and buildings during generation.
- Trees, crops and grass share meshes and switch to simpler shapes with distance. Nearby grass bends along a short line behind the player. A teleport resets that line.
- Loaded rivers share one reflected view. It sleeps beyond the river bounds and skips fine ground cover. Footstep rays drive a pool of four ripples, two splash emitters and up to 24 fading impressions.
- One local batch draws pollen or snow. Turning off **Grass effect** also hides that batch. Snow on the ground depends on elevation and slope. This pass adds no weather cycle.

See the [source textures and generation prompts](../assets/world/CREDITS.md).

## Seed 681

Each row shows the same camera and equipment before and after RPG-112. Open a screenshot for a larger view.

| View | Before | After |
| --- | --- | --- |
| Goldfields | [![Goldfields before](screenshots/environment/fields-before.jpg)](screenshots/environment/fields-before.jpg) | [![Goldfields after](screenshots/environment/fields-after.jpg)](screenshots/environment/fields-after.jpg) |
| Alder Downs | [![Alder Downs before](screenshots/environment/barn-before.jpg)](screenshots/environment/barn-before.jpg) | [![Alder Downs after](screenshots/environment/barn-after.jpg)](screenshots/environment/barn-after.jpg) |
| Reedford crossing | [![Reedford crossing before](screenshots/environment/bridge-before.jpg)](screenshots/environment/bridge-before.jpg) | [![Reedford crossing after](screenshots/environment/bridge-after.jpg)](screenshots/environment/bridge-after.jpg) |
| Highhaven market | [![Highhaven market before](screenshots/environment/market-before.jpg)](screenshots/environment/market-before.jpg) | [![Highhaven market after](screenshots/environment/market-after.jpg)](screenshots/environment/market-after.jpg) |
| Thornwood river | [![Thornwood river before](screenshots/environment/brook-before.jpg)](screenshots/environment/brook-before.jpg) | [![Thornwood river after](screenshots/environment/brook-after.jpg)](screenshots/environment/brook-after.jpg) |
| Thornwood trail | [![Thornwood trail before](screenshots/environment/wood-before.jpg)](screenshots/environment/wood-before.jpg) | [![Thornwood trail after](screenshots/environment/wood-after.jpg)](screenshots/environment/wood-after.jpg) |
| Frostgate Pass | [![Frostgate Pass before](screenshots/environment/snow-before.jpg)](screenshots/environment/snow-before.jpg) | [![Frostgate Pass after](screenshots/environment/snow-after.jpg)](screenshots/environment/snow-after.jpg) |
| Briar Glen | [![Briar Glen before](screenshots/environment/briar-before.jpg)](screenshots/environment/briar-before.jpg) | [![Briar Glen after](screenshots/environment/briar-after.jpg)](screenshots/environment/briar-after.jpg) |
| Ember Ridge | [![Ember Ridge before](screenshots/environment/ember-before.jpg)](screenshots/environment/ember-before.jpg) | [![Ember Ridge after](screenshots/environment/ember-after.jpg)](screenshots/environment/ember-after.jpg) |
| Explore Valley | [![Explore Valley before](screenshots/environment/valley-before.jpg)](screenshots/environment/valley-before.jpg) | [![Explore Valley after](screenshots/environment/valley-after.jpg)](screenshots/environment/valley-after.jpg) |
| Valley river | [![Valley river before](screenshots/environment/valley_water-before.jpg)](screenshots/environment/valley_water-before.jpg) | [![Valley river after](screenshots/environment/valley_water-after.jpg)](screenshots/environment/valley_water-after.jpg) |
| Valley farms | [![Valley farms before](screenshots/environment/valley_field-before.jpg)](screenshots/environment/valley_field-before.jpg) | [![Valley farms after](screenshots/environment/valley_field-after.jpg)](screenshots/environment/valley_field-after.jpg) |

## Repeat the comparison

Use Godot 4.8 with the same graphics driver, window size and power settings for both revisions. Close the editor and other games. Start from the repository root on the environment branch. This example uses a temporary copy of the merged RPG-110 baseline so it leaves the current checkout alone.

```bash
report=$(mktemp -d)
mkdir "$report/baseline"
git archive 3d77b00 | tar -x -C "$report/baseline"
godot --headless --path "$report/baseline" --editor --import --quit
godot --headless --path . --editor --import --quit
probe="$PWD/tools/environment/profile.gd"

godot --path "$report/baseline" --audio-driver Dummy --disable-vsync --fixed-fps 60 \
  --script "$probe" -- width=1920 modes=high,low,bare out="$report/before"
godot --path . --audio-driver Dummy --disable-vsync --fixed-fps 60 \
  --script "$probe" -- width=1920 modes=high,low,bare out="$report/after"
python3 tools/environment/compare.py --before "$report/before" --after "$report/after"
printf 'Results in %s\n' "$report"
```

The [probe](../tools/environment/profile.gd) creates a temporary Rogue and equips the same kit for every trip. It changes preferences in memory and closes both scenes. Add `pictures` after `--` to save a JPEG **after** each sample. Use a fresh output directory for each run. Each `results.json` includes the adapter, resolution, seed, camera transforms, frame times in milliseconds, draw calls, primitives and video memory in bytes.

- Defaults are `width=1280` at 16:9, `seed=681`, `warmup=36`, `samples=120` and `modes=high`.
- `low` keeps grass and lowers shadows. `bare` disables grass and shadows. Running `bare` alone also skips building Valley grass on entry.
- To time movement, replace `modes=high,low,bare` in both commands with `sprint samples=360`. Each trial follows the road for six simulated seconds in each of six locations on High. Save these runs in separate output directories.
- Use the same seed and verify the camera transforms match before comparing two runs. At each viewpoint the probe waits for terrain and resets the camera before warmup. Use [the streaming recorder](streaming.md#reproduce-the-checks) to measure travel between viewpoints. Keep the game window visible. Run with a graphics driver for timing and GPU readback.

The [comparison script](../tools/environment/compare.py) uses only the Python 3 standard library. Pass multiple directories after each flag to combine repeated runs. Add `--csv` to print the individual results. It rejects mismatched camera transforms, view order, seeds, sample settings, adapters, renderers, resolutions and Godot versions.

For correctness checks run `tests/landscape.gd`, `tests/world.gd`, `tests/vegetation.gd`, `tests/north_road.gd` and `tests/byways.gd` as described in the [test list](../README.md#from-a-fresh-clone).
