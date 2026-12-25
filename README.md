# asymetriskt_rpg

Robert and Paul are building a 3D medieval co-op RPG in Godot. Each player explores the world from an over-the-shoulder perspective.

## Getting started

```sh
git clone https://github.com/crazyrobban/asymetriskt_rpg.git
cd asymetriskt_rpg
godot --version
```

The project is in planning. We'll agree on the Godot version in RPG-02, then add `project.godot` and a playable test scene in RPG-03.

Discuss game design on the [idea board (in Swedish)](IDEAS.md), claim work on the [task board](TASKS.md), and see the [contributor guide](AGENTS.md) for repository conventions.

## Planned builds

A build script will create the `build/` folder at the repository root and export both a Linux executable and a Windows executable (`.exe`) into it. Each run will rebuild both binaries from the current local source. Git ignores the entire `build/` folder.
