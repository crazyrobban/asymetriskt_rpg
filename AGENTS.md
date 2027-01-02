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

Before building a foundational system, check what the project's Godot version and shared code already provide. Prefer reuse, extension or a combination when it serves the requested design, usability, performance and technical needs. Choose custom code when it serves those needs better. Preserve requested behaviour and future design options. Explain significant trade-offs. Keep gameplay calculations shared across [Game Lab and the game](tools/game_lab/README.md#reusing-godot-and-shared-gameplay-code).

### Resource lifecycle

Apply these principles across the game, tools and tests. See [Game Lab lifecycle checks](tools/game_lab/README.md#resource-lifecycle).

1. Keep saved definitions separate from live objects. Reading character or item data must work without spawning a character or equipping an item.
2. Create runtime resources when needed. In inherited scenes, wait until the final script is in place before creating models, audio nodes or previews.
3. Give each resource a clear owner. Make the owner responsible for cleanup on cancellation, replacement and exit. When detaching a node, reattach it or free it.
4. Test repeated use. Compare live objects and detached nodes after warm-up, repeated open and close cycles and teardown. Investigate continued growth.
5. Treat unexpected Godot errors and warnings as failed verification, even when assertions pass and the process exits successfully. Check the full log through shutdown. Identify expected diagnostics explicitly in tests that deliberately provoke them.

### Scope review for shared mechanics

For a new mechanic or a significant extension, cover these seven questions in the [guideline conflict check](#guideline-conflict-check). Keep the review brief for small changes.

1. What does the project's Godot version already handle? Check the relevant API and project settings.
2. What shared game or Game Lab code already solves this? Trace the actual callers and tests.
3. What partially working behaviour can be extended while keeping existing data and defaults usable?
4. Which [planned systems](GAME_SYSTEM_DEPENDENCIES.md) depend on the result or already own part of the behaviour?
5. Which game rules need custom code? Give each rule one owner. Keep shared evaluation separate from side effects.
6. What should designers configure, inspect, reset and test in Game Lab? Verify the same rules against isolated published data where supported.
7. What needs a future consumer or runtime context? Record the dependency and a concrete example in the checklist. Keep unavailable controls hidden.

For [selection and targeting](tools/game_lab/selection_and_targeting.md), let providers supply candidates and context, shared rules select them and the consuming mechanic act on the result. Keep live state off shared definitions. Use Godot for spatial queries when a consumer needs them. Preserve independent grants even when they refer to the same definition.

For [random selection](tools/game_lab/selection_and_targeting.md#shared-random-selection), keep weights, draw count and duplicate policy on the individual rule requesting the draw. Groups define membership and selections determine eligibility. Share the draw logic and Game Lab controls for equal chances, calculated weights and individual overrides. Keep AI preferences independent of reward chances.

### Game Lab designer control

The designer stays in control. A designer should be able to tell what they are editing, what they can do, how and why to do it, who else is affected, what changed, why something did not work and how to undo it without consulting a manual. This takes precedence over individual layout conventions.

Follow the [interface principles](tools/game_lab/README.md#designer-control) and [usability check](tools/game_lab/refinement_checklist.md#designer-control) for every Game Lab editor. Prioritise clarity, control, guidance, transparency, discoverability, immediate feedback, reversibility, consistency, context and visible ownership. Keep shared features modular. Use the responsible system’s calculations and explanations. Opening or inspecting an existing definition must never silently change its behaviour or migrate incompatible choices.

### Game Data Library

Follow the [item definition safeguards](tools/game_lab/item_definitions.md#ownership-and-migration-safeguards). Use one direct base type per item definition. Keep types independent and represent broader classifications with tags, groups or selections. When duplicating an item, preserve its type and shared links, give the item and its owned entries fresh identities and leave reviews, publication and work flags behind. Verify the copy can be changed without affecting its source. Apply this model as other item editors are revised.

Use [direct configuration and optional reuse](tools/game_lab/README.md#direct-configuration-and-optional-reuse). Following a source keeps inheritance live. Turning it off preserves the current assignments locally. Saving as reusable creates a separate definition without relinking the author. Explain the effect of restoring a source and protect local changes before clearing them.

A weapon type determines the proficiency a character trains. Keep scores on the character, keyed by proficiency. Keep rewards separate. Slot availability belongs to equipment. A moveset carries skill assignments and optional animation overrides. Use shared resolution for previews and saves, preserve existing authored data and verify the [three release checks](tools/game_lab/item_definitions.md#three-release-checks).

Keep specialised controls where appropriate. Share validation and ownership rules. Creating settings directly on their owner should not require a separate local entity.

Apply the [two inheritance rules](tools/game_lab/README.md#inheritance-across-game-lab) across Game Lab. Single values inherit or use a local override. Collections keep inherited entries read-only and support disabling, re-enabling and adding independent local entries. Show the source, effective result and consequences of restoring inheritance. A pool of available skills is a collection. The skill assigned to one slot is a single value.

Register each category once in the [Library catalogue](tools/game_lab/library_catalog.gd). Use the [shared navigation](tools/game_lab/library_navigation.gd) for browsing, filtering, pins and draft protection. Keep specialised forms and validation in their editors. Use an adapter for an embedded editor. Changing where a category appears must preserve saved kinds, UUIDs, references and publication behaviour.

Follow the [navigation checks](tools/game_lab/refinement_checklist.md#navigation-panels-across-game-lab). A category opens guidance and any applicable list. Wait for the designer to choose an entry. Keep examples read-only and distinguish editor support from gameplay support even when development labels are hidden. Test through the actual Library, including a pending edit, direct links and the return path. Use isolated data.

### Shared Game Data workspace

Follow the [workspace safeguards](tools/game_lab/shared_workspace.md#implementation-and-safeguards) and [migration checks](tools/game_lab/refinement_checklist.md#rpg-244-shared-workspace). Open editors through the real Library and workspace. Keep navigation, scope, session controls, supporting information, conflict review and save actions shared. Keep domain fields, validation and calculations in their existing owners. Preserve unfinished local input, stable identity, filters and return paths. Pinned information and temporary previews must never change what is edited or saved.

Keep **Apply**, **Save draft**, **Save as complete** and **Publish** distinct. Save selected definitions from the last saved baseline. Require explicit selection for other authored definitions. Check for external changes before writing, protect unresolved conflicts and confirm destructive choices. Test the actual routes, close and reload with isolated files. Verify what was written and that publication stayed unchanged. Retain necessary compatibility routes until their replacements are verified.

### Game Lab editor completion

Use the [seven completion checks](tools/game_lab/refinement_checklist.md#standard-editor-completion-process) for every editor. Record **Editor complete** and **Gameplay integration complete** separately. Give deferred checks a consumer, example and expected outcome.

- Where compact and expanded views suit an editor, use [one editing session](tools/game_lab/README.md#one-editing-session-across-views). Switching views must preserve the draft, examples, comparison baseline, validation and navigation state. Share the same Confirm and Cancel actions. Keep ownership visible and leave expansion to the designer.
- Use [shared descriptions and optional design notes](tools/game_lab/README.md#names-summaries-and-design-notes) across Game Lab. Generate mechanical explanations from effective rules and evaluation results. Keep custom names and designer notes independent of those explanations. Reuse existing note fields where available. Never use design notes to drive gameplay or populate player-facing text.
- Keep calculation results transparent. The system that evaluates a rule provides its inputs, applied and ignored sources, limits, intermediate steps and result. Use that report for previews and inspection. Compare against a fixed opening snapshot. Label temporary examples explicitly and never persist them.
- Reuse [numerical inputs](tools/game_lab/numerical_value_editor.gd) and other controls where they fit. Keep unfinished methods in the open session. Confirm only the chosen method. Preserve existing choices, references and saved data when opening or cancelling.
- Support reversible disabling wherever an entry can remain valid without taking effect. Keep its identity, settings and owner. Distinguish deliberate disabling from a missing prerequisite, suppression by another rule and permanent removal. Change a trait as a whole on its recipient.
- Provide sensible defaults with visible exceptions and resets. Share components for demonstrated needs. Keep specialist editors independent and avoid a universal form that dictates every editor's layout.

### Game Lab conditions

- Follow the [condition workflow](tools/game_lab/README.md#condition-editor-walkthrough-rpg-206). Build local checks on the owning definition. Keep existing shared references and inherited identities intact. A trigger decides whether to respond to an event. Each effect decides whether it can run when applied. The consumer supplies the participants and timing.
- Use the [shared evaluator](game_data/condition_tree.gd) for examples and supported consumers. Evaluation must be read-only. Missing information stays unavailable even when reversed. Distinguish an unfinished group from intentionally removing the last restriction. Give the designer an immediate warning and a way to undo.
- Reuse the [temporary example session](tools/game_lab/temporary_examples.gd) and compare the opening and draft rules against identical inputs. Keep examples, navigation, undo history and unfinished alternatives out of saved data. Keep design notes out of mechanical descriptions.
- Reuse the same equipment match count for requirements, scaling and formula input. Keep activation separate from numerical changes. Test boundaries and failed checks as well as successful results. Check save, reload and publication in an isolated library before marking an editor complete.

### Gameplay modifier support

Follow the [modifier editor architecture and scope](tools/game_lab/modifier_editor_scope.md). Keep the definitions of operations, value types, targets and compatibility independent of saved modifier instances. Generate compatible choices from the owner's context and the available stats, properties and damage types, even with zero completed modifiers. New modifiers belong to their owner. Reuse through inheritance, traits, formulas and selections. Keep the underlying numerical and targeting capabilities when retiring the standalone library.

When adding or changing numerical gameplay properties, make suitable values available to the shared modifier system by default. Give designers control over [which stats accept modifiers](tools/game_lab/README.md#which-stats-accept-modifiers). Apply the same rule to every source, including traits, equipment and temporary effects. A locked stat ignores attempted modifiers. Leave its value and unrelated effects intact. Preserve technical safety limits and existing explicit choices. Verify both allowed and locked cases in the supported preview and gameplay paths.

Follow the [Game Lab rule for conditional bonuses](tools/game_lab/README.md#conditional-bonuses). Modifiers describe numerical changes. Adding points to one damage type, converting damage or gaining extra damage can introduce a type on a weapon. Percentage changes and subtractions need matching damage. Keep the primary physical type on the weapon type. Keep activation conditions off new modifiers and their assignments. Use a trait for a conditional passive bonus, a trigger and effect for an event-driven action, and a status for a bonus that persists. Decision 17 allows a clean start for the [three named starter modifiers and their four assignments](tools/game_lab/modifier_editor_scope.md#clean-start-inventory) during implementation. Preserve unrelated data and published snapshots.

Follow the [ownership rule for inherited modifiers and traits](tools/game_lab/README.md#inherited-modifiers-and-traits). On the receiving entity, keep each inherited grant read-only. Disable or re-enable the whole grant by source. Re-enabling uses current source values and preserves independent local additions. Do not offer replacement or inherited entry overrides. Preserve ordinary property overrides.

Follow the [damage origin rule](tools/game_lab/README.md#damage-origin) for both conversion and additional damage. Read the same starting values once. Preserve each component’s original and final types for offensive bonuses, counting each modifier application once per component. Use the final type for defence. Keep this calculation shared across previews and gameplay.

## Guideline conflict check

Keep the check proportional to the change. It is part of the work and adds no approval step.

1. Before implementation, compare the proposed approach with the user's intended outcome, task completion checks and relevant guidelines. Look for lost functionality, unnecessary complexity and conflicting requirements.
2. Resolve implementation choices within the agreed scope. If a design preference conflicts with an explicit requirement, preserve the requirement and explain the trade-off. Ask only when an unresolved choice needs the user's decision.
3. Before completion, verify the result against the same requirements and the affected workflows. Report material conflicts, how they were resolved and any remaining gaps.

## Game Lab beta

Follow the [Game Lab usability guidelines](tools/game_lab/README.md#game-lab-usability). Keep common tasks simple with sensible defaults, familiar controls and plain language. Make advanced settings discoverable and collapsed by default. Keep active changes, their scope and errors visible. Let designers inspect, override and reset automatic choices where applicable. Check the ordinary workflow as well as the advanced one.

For new and changed Game Lab controls, follow the [terminology guide](tools/game_lab/terminology.md) and [wording review](tools/game_lab/README.md#wording-review). Write for RPG players without development experience. Keep display text separate from saved keys. Explain what changes, who is affected and how to undo it. Verify the wording in the rendered ordinary and advanced paths, including relevant defaults, errors, resets and comparisons. Record remaining usability issues and their planned step in the [audit report](tools/game_lab/wording_audit.md). Review consistency between related editors at each phase boundary. Use the existing completion checks for this review.

When asked to “add to ideas” during Game Lab work, use [Game Lab ideas](tools/game_lab/IDEAS.md) in English. Keep gameplay proposals on the [general idea board](IDEAS.md) in Swedish. Split mixed proposals by topic and link between the two boards. Use the [refinement checklist](tools/game_lab/refinement_checklist.md) for agreed work.

Game Lab saves editable resources under `game_data/definitions/`. Gameplay reads the separate `game_data/published/` resources. The previous `game_data/published.tres` is a migration source. Preserve UUIDs across both copies. Use isolated paths under `.godot/` for publication tests. See [the publishing guide](tools/game_lab/README.md#publish-one-definition) and [session handover](SESSION_HANDOVER.md).

## Structure and style

When adding gameplay code, group related scenes and scripts by feature. Use `assets/` for shared resources and `tests/` for automated checks. For GDScript, use tabs for indentation, `snake_case` for files and functions, and `PascalCase` for classes. No formatter or linter is configured.

## Testing and pull requests

Run regression tests before merging. After importing assets, run `godot --headless --path . --fixed-fps 60 --script tests/smoke.gd` and verify the task’s completion check. For multiplayer changes, test independent controls, cameras, and shared quest progress across two instances.

Before committing, run `git status --short` and `git diff --cached --check`. Use a short imperative subject such as `Add courtyard spawn points`.

Include the task ID, changes, test results, remaining issues, and screenshots for visual changes in the pull request. Once the completion check passes, mark the task `Done` in that pull request and retain the owner.

**Obtain explicit approval before merging into `main`.**
