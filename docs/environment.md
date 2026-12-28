# North Road and Explore Valley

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
printf 'Results in %s\n' "$report"
```

The [probe](../tools/environment/profile.gd) creates a temporary Rogue and equips the same kit for every trip. It changes preferences in memory and closes both scenes. Add `pictures` after `--` to save a JPEG **after** each sample. Use a fresh output directory for each run. Each `results.json` includes the adapter, resolution, seed, camera transforms, frame times in milliseconds, draw calls, primitives and video memory in bytes.

- Defaults are `width=1280` at 16∶9, `seed=681`, `warmup=36`, `samples=120` and `modes=high`.
- `low` keeps grass and lowers shadows. `bare` disables grass and shadows. Running `bare` alone also skips building Valley grass on entry.
- Use the same seed and verify the camera transforms match before comparing two runs. Keep the game window visible. Run with a graphics driver for timing and GPU readback.

For correctness checks run `tests/landscape.gd`, `tests/world.gd`, `tests/vegetation.gd`, `tests/north_road.gd` and `tests/byways.gd` as described in the [test list](../README.md).
