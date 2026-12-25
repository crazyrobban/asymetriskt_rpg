# Repository Guidelines

## Project Structure & Module Organization

The `RPG_Projekt` workspace currently has no source files, tests, assets, or build configuration. Use the following layout as a starting point unless the chosen framework provides its own structure.

- Place application code in `src/` and group related files by feature.
- Mirror source directories under `tests/` so contributors can find the checks for each feature.
- Store shared resources in `assets/`, grouped by type, such as `assets/audio/` and `assets/textures/`.

Keep generated builds and local caches out of version control. Add their specific paths to `.gitignore` when introducing the tools that create them.

## Build, Test, and Development Commands

No build, run, or test commands are configured yet. When adding the first runnable feature, document the required tool versions and exact setup, run, build, and test commands in `README.md`. Verify them from a clean checkout.

In a Git checkout, run these checks from the repository root before committing.

- `git status --short` lists changed and untracked files.
- `git diff --cached --check` flags whitespace errors and conflict markers in staged changes.

## Coding Style & Naming Conventions

Follow the selected language’s standard formatter and indentation rules. Use consistent indentation within each file. For Markdown, use descriptive headings and spaces for nested lists. No formatter or linter is currently configured.

## Testing Guidelines

No test framework or coverage threshold is defined. Adopt the chosen runner’s test discovery rules. Name tests after observable behavior, such as `test_inventory_rejects_duplicate_item`. For bug fixes, verify that the regression test fails before the fix and passes afterward.

## Commits & Pull Requests

No Git history was available to establish a commit convention. Use short, imperative subjects such as `Add inventory capacity checks`. Keep each commit focused on one change.

Describe the change and its purpose, link related issues, and list the checks you ran. Include screenshots for visible changes. If automated tests are unavailable, provide manual steps and the expected result.
