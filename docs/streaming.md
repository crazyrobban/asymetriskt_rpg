# Walking the North Road

Walk north from **Goldfields** into **Alder Downs**. The name changes at the sign. Continue 32 metres beyond the sign and watch Reedford join the loaded sections. Run 32 metres back into Goldfields to release it. [Watch the round trip](screenshots/north-road-streaming.mp4).

![Heading for the first pass with the developer terrain display enabled](screenshots/stream-approach.jpg)

## Try it in Godot 4.8

Choose **North Road** for normal play. To see the live terrain list, open the repository in a terminal and run

```sh
godot --path . --script tools/environment/streaming.gd -- --watch --seed=681 --zone=2
```

This starts a temporary Rogue just north of the first sign. Turn around, hold **Shift** and **W** to run back through it, then retrace your steps. The gold marker is your position. **Sampling** means a worker is calculating terrain. **Sampled** means the data is waiting off screen. **Building** means Godot is adding the scene and collision over several frames. **Ready** means the section is playable. The panel also counts scene nodes and memory allocated by Godot. Hold **M** for the map. The overlay appears only with `--watch`.

- Try `--zone=7` for Briar Glen or `--zone=8` for Ember Ridge. Each has three exits. The two side routes share terrain with the main road, so a change of area need not trigger a load.
- Press **I** and right-click an item to leave a pouch. Travel two sections away and return. Collect it with **F** and repeat the trip to check it is gone. **R** in solo play starts a fresh layout and restores your travel kit.
- In co-op, leave a guest at the Amber Hart in Highhaven while the host goes north. The guest can still order. Meet again to check the round and seats. Terrain follows each player's own camera and character.

## A round at the Amber Hart

These are two game clients on the same PC. The host had unloaded Highhaven and was 1,729 m from the guest. The order still reached both players. When they met again, both collected their drinks and sat together. Only the host could see and retrieve the hat left at the bar.

| Host in Goldfields | Guest in Highhaven |
| --- | --- |
| ![The host receives an order notification with only Goldfields and Alder Downs loaded](screenshots/stream-host.jpg) | ![The guest sees both mugs on the counter](screenshots/stream-guest.jpg) |

## What stays in memory

The route plan keeps the seed, passes, paths, cave layout and landmarks. Each client owns at most three 800 m terrain sections, normally the current one and its neighbors. At either end it needs only two. A 32 m buffer stops repeated steps across a sign from rebuilding the world. The HUD uses the actual position immediately.

About 96 m before a gate, one worker starts sampling the next section. A short reversal keeps these samples. Back away more than 128 m to cancel the work. The main thread retires the distant one before building replacements. It checks a 1.6 ms budget between pieces of work. Individual operations can take longer. The first departure and deliberate rerolls use the existing arrival card. Ordinary pass crossings never open one. If a fall sends you back to a distant start, the controller waits for collision at the destination before applying gravity.

The camera’s far plane is at most 640 m. When turning, its corners can extend farther along the road, so the camera limits their reach to 672 m. At a normal window change the next section starts 768 m away. That leaves roughly 14 seconds to finish construction at a 6.5 m/s sprint, even looking diagonally.

To add a landmark, parent its visuals and collision to the owning section, use a named random stream from the route and yield between groups with `await budget.pause()`. Release external references in `leave_section()` or on tree exit. Keep changes outside disposable nodes. Gear owns dropped item locations, the shared clock drives town activity and the inn service keeps the party's orders and seats.

## Reproduce the checks

```sh
godot --headless --path . --fixed-fps 60 --script tests/streaming.gd
godot --headless --path . --fixed-fps 60 --script tests/north_road.gd
godot --headless --path . --fixed-fps 60 --script tests/byways.gd
godot --headless --path . --script tests/tavern_party.gd -- 2
godot --headless --path . --script tests/host_migration.gd -- 3 stream
```

On the main road and both byways, the walking tests check every physics step for a loading screen, a stopped controller or missing ground. The streaming test checks for duplicate sections, stale actors, interrupted builds, lost drops, missing collision, river effects and memory growth. The solo budget is **9,000 scene nodes** and **96 MiB above the trailhead** in Godot's static allocation counter. This excludes video memory and does not measure total process memory.

For a recorded trip at 1920 × 1080, start at the southern end with a renderer enabled.

```sh
godot --path . --disable-vsync --fixed-fps 60 \
  --rendering-method gl_compatibility --rendering-driver opengl3 \
  --script tools/environment/streaming.gd -- \
  --seed=681 --full --csv=/tmp/north-road.csv
```

Use `--rendering-method forward_plus --rendering-driver vulkan` for Vulkan. Choose a new CSV path for each run. Omit `--full` for the short gate approaches, or add `--laps=2` for repeat visits. Fixed steps control movement. The recorder measures elapsed time between rendered frames, checks the player's footing and reports the smallest distance from the projected view to an unfinished section.

To check all 14 approaches in one full lap, run

```sh
python3 tools/environment/stream_report.py /tmp/north-road.csv --renderer OpenGL --seed 681
```

To run the same recorder on the last version that loaded all eight sections, use a temporary checkout. Finish one run before starting the next. Keep video settings and the driver cache conditions the same.

```sh
previous=$(mktemp -d)
git archive 9c5bbc1 | tar -x -C "$previous"
godot --headless --path "$previous" --editor --import --quit
godot --path "$previous" --disable-vsync --fixed-fps 60 \
  --rendering-method gl_compatibility --rendering-driver opengl3 \
  --script "$PWD/tools/environment/streaming.gd" -- \
  --seed=681 --baseline --full --csv="$previous/before.csv"
python3 tools/environment/stream_report.py /tmp/north-road.csv \
  --before "$previous/before.csv" --renderer OpenGL --seed 681
```

The comparison requires all eight sections in the earlier run. It rejects an incomplete trip or any difference in the recorded horizontal positions and travel directions.

## Measured round trips

The test followed the same 13.18 km path in each build, including the bends. It recorded 121,772 frames per trip at 1920 × 1080 with VSync off. Each run used a fresh driver cache on Linux with Godot 4.8, a Core i9-11900K and a GeForce RTX 4070 SUPER. The game used its default graphics effects. Results vary by machine, driver and seed.

[Compare the seven main passes in both directions](benchmarks/streaming.csv). Each CSV row covers the 100 metres on each side of a sign. The table below covers the whole trip. P99 is the time that 99% of frames met or beat. Godot reports video allocations separately.

| Renderer | Terrain | Peak nodes | Godot MiB | Video MiB | P99 ms | Worst ms | Over 33.3 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| OpenGL | All eight | 23,707 | 375.2 | 927.0 | 8.74 | 130.80 | 4 |
| OpenGL | Streamed | 6,321 | 224.4 | 874.6 | 8.92 | 27.18 | 0 |
| Vulkan | All eight | 23,710 | 444.8 | 1,032.0 | 3.45 | 8.05 | 0 |
| Vulkan | Streamed | 6,322 | 288.8 | 928.0 | 3.50 | 10.20 | 0 |

Streaming cut the peak node count by 73% on both renderers. Peak static allocation fell by 40% on OpenGL and 35% on Vulkan. The streamed runs peaked about 44 and 47 MiB above their respective trailhead readings, within the 96 MiB budget. Typical frame times changed little. During section changes the slowest frames took 19.77 ms on OpenGL and 10.20 ms on Vulkan. Unfinished terrain stayed at least 92.28 m past the projected view.

Initial preparation is separate. With a fresh driver cache the first view took 24.9 seconds on OpenGL and 15.0 seconds on Vulkan. The original times were 25.9 and 14.8 seconds.

For the side roads, the player followed both through routes and both spurs out and back. The two renderers matched all 67,149 recorded positions and area IDs. Across the 12 crossings, the slowest frame within two seconds of a sign took 4.24 ms on OpenGL and 2.30 ms on Vulkan. The full side trips peaked at 27.79 and 8.36 ms respectively.

The [scenery benchmark](environment.md) also compared 12 stationary views and the endpoints of six sprints on OpenGL at 1280 × 720. All 18 camera transforms matched across builds. Grass, water and moving characters may appear at different points in their animations.

In a separate Vulkan test, eight items were left in different sections. After 48 section visits, each item was recovered once at its original position. None reappeared on three more checks. Godot reported 235.5–235.7 MiB allocated and zero orphaned nodes across the three returns to the start.
