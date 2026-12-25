# Repository Guidelines

## Project and scope

Robert and Paul are building `asymetriskt_rpg`, a 3D medieval co-op RPG in Godot with an over-the-shoulder camera. The proposed first milestone is a shared quest playable from two computers. See [README.md](README.md) for setup and [TASKS.md](TASKS.md) for dependencies and completion checks.

## Claiming work

- Check the latest task board on `main` before starting. Pick an `Unclaimed` task whose dependencies are complete.
- Set the owner to `Robert` or `Paul` and the status to `In progress`. Get the claim onto `main` so both creators can see it.
- For blocked work, set `Blocked` and record the task ID and what you need under “Blockers and playtest notes.”

## Development and builds

The single-player prototype uses Godot 4.8. Open `project.godot` and press F5 for the main menu. Run `levels/test_level.tscn` with F6 to skip the menu. Keep the gridded plane clear for testing mechanics. The reusable character controller and camera live in `player/`.

The planned build script will export Linux and Windows executables from the current local source into `build/` at the repository root. No build script exists yet. Keep the script under version control and leave `build/`, `.godot/`, and export credentials out of Git.

## Structure and style

When adding gameplay code, group related scenes and scripts by feature. Use `assets/` for shared resources and `tests/` for automated checks. For GDScript, use tabs for indentation, `snake_case` for files and functions, and `PascalCase` for classes. No formatter or linter is configured.

## Testing and pull requests

Use the task’s completion check as the acceptance test. After importing assets, run `godot --headless --path . --fixed-fps 60 --script tests/smoke.gd`. For multiplayer changes, run two instances and verify independent controls and cameras on both. Check that shared quest progress matches.

Before committing, run `git status --short` and `git diff --cached --check`. Use a short imperative subject such as `Add courtyard spawn points`.

Reference the task ID in the pull request. Describe the change, how you tested it, and any remaining issues. Include screenshots for visual changes. Once the completion check passes, mark the task `Done` in the same pull request and retain the owner.
