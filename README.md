# asymetriskt_rpg

Robert and Paul are building a 3D medieval co-op RPG in Godot. Each player explores the world from an over-the-shoulder perspective.

## Run the prototype

Open `project.godot` in Godot 4.8 and press **F5**. Choose **Enter Test Level** to load the single-player sandbox. The only terrain is a flat 100 × 100 metre plane with a one-metre grid. Walk off an edge to respawn at the centre.

| Input | Action |
| --- | --- |
| Mouse or arrow keys and Enter | Navigate the menu |
| W A S D | Move relative to the camera |
| Shift | Hold to sprint |
| Mouse | Orbit the character |
| Esc | Close controls or return to the menu |

### From a fresh clone

```sh
git clone https://github.com/crazyrobban/asymetriskt_rpg.git
cd asymetriskt_rpg
godot --version
godot --headless --path . --import
godot --path .
```

Run `godot --headless --path . --fixed-fps 60 --script tests/smoke.gd` to check menu navigation, movement, camera-relative steering, and respawning. Omit `--headless` to exercise mouse orbit as well.

To try a mechanic directly, open `levels/test_level.tscn` and press **F6**. The reusable controller and camera are in `player/player.tscn`.

Discuss game design on the [idea board (in Swedish)](IDEAS.md), claim work on the [task board](TASKS.md), and see the [contributor guide](AGENTS.md) for repository conventions.

See [menu artwork and font credits](assets/menu/CREDITS.md).

## Planned builds

A build script will create the `build/` folder at the repository root and export both a Linux executable and a Windows executable (`.exe`) into it. Each run will rebuild both binaries from the current local source. Git ignores the entire `build/` folder.
