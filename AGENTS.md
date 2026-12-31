# Repository Guidelines

## Project and scope

Robert, Paul and Linus are building `asymetriskt_rpg`, a 3D medieval co-op RPG in Godot with an over-the-shoulder camera. The proposed first milestone is a shared quest playable from two computers. See [README.md](README.md) for setup and [TASKS.md](TASKS.md) for dependencies and completion checks.

## Task and branch workflow

1. Always synchronize with the latest `main` before starting a task. Never overwrite another contributor’s uncommitted changes. Use a separate worktree if needed.
2. Pick an `Unclaimed` task with completed dependencies. Set the owner to `Robert`, `Paul` or `Linus` and the status to `In progress`. Push the claim to `main` so the whole team can see it.
3. Automatically create a feature branch from updated `main` for each task. Use `<owner>/RPG-<number>-<short-description>`, for example `robert/RPG-13-build-script`.
4. Automatically commit and push completed work to that feature branch. If blocked, set `Blocked` and record the task ID and blocker under “Blockers and playtest notes.”

Minor documentation updates, including task claims, may go directly to `main`.

## Development and builds

The single-player prototype uses Godot 4.8. Open `project.godot` and press F5 for the main menu. Run `levels/test_level.tscn` with F6 to skip the menu. Keep the gridded plane clear for testing mechanics. The reusable character controller and camera live in `player/`.

The planned build script will export Linux and Windows executables into `build/`. Track the script and keep `build/`, `.godot/`, and export credentials out of Git.

Before building a foundational system, check what the project's Godot version and existing project code already provide. Reuse or extend suitable functionality. If a custom implementation is needed, explain the gap it fills. Keep gameplay calculations shared across [Game Lab and the game](tools/game_lab/README.md#reusing-godot-and-shared-gameplay-code).

## Game Lab beta

When asked to “add to ideas” during Game Lab work, use [Game Lab ideas](tools/game_lab/IDEAS.md) in English. Keep gameplay proposals on the [general idea board](IDEAS.md) in Swedish. Split mixed proposals by topic and link between the two boards. Use the [refinement checklist](tools/game_lab/refinement_checklist.md) for agreed work.

Game Lab saves editable resources under `game_data/definitions/`. Gameplay reads the separate `game_data/published/` resources. The previous `game_data/published.tres` is a migration source. Preserve UUIDs across both copies. Use isolated paths under `.godot/` for publication tests. See [the publishing guide](tools/game_lab/README.md#publish-one-definition) and [session handover](SESSION_HANDOVER.md).

## Structure and style

When adding gameplay code, group related scenes and scripts by feature. Use `assets/` for shared resources and `tests/` for automated checks. For GDScript, use tabs for indentation, `snake_case` for files and functions, and `PascalCase` for classes. No formatter or linter is configured.

## Testing and pull requests

Run regression tests before merging. After importing assets, run `godot --headless --path . --fixed-fps 60 --script tests/smoke.gd` and verify the task’s completion check. For multiplayer changes, test independent controls, cameras, and shared quest progress across two instances.

Before committing, run `git status --short` and `git diff --cached --check`. Use a short imperative subject such as `Add courtyard spawn points`.

Include the task ID, changes, test results, remaining issues, and screenshots for visual changes in the pull request. Once the completion check passes, mark the task `Done` in that pull request and retain the owner.

**Obtain explicit approval before merging into `main`.**
