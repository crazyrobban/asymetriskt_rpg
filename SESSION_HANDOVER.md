# Game Lab session handover

Updated 2026-12-30 for Paul, Robert and Linus. Game Lab is still in beta. RPG-149 implemented individual publishing, Stage 1. **The next unchecked priority is Phase 1, step 5, inheritance for individual list entries.** No new implementation task has been claimed.

## Start here

1. Open the **Game Lab beta** worktree. On Paul's machine it is `..\rpg-149-publishing` beside `asymetriskt_rpg`. Run `git worktree list`, `git status --short --branch` and `git log -1 --oneline` to check the location and any local edits. The original checkout had local changes including `project.godot` and import files. Leave them intact.
2. The latest beta is [paul/RPG-149-individual-publishing](https://github.com/crazyrobban/asymetriskt_rpg/tree/paul/RPG-149-individual-publishing). Use the branch tip. It includes the previous beta at `9a4a4bf` and the task claim from `origin/main` at `4d7ca5e`. Main lacked Game Lab at handover. Fetch and check ancestry again before starting work.
3. Read [AGENTS.md](AGENTS.md) for repository rules and [TASKS.md](TASKS.md) for claims and dependencies. RPG-149 is marked Done on the feature branch and In progress on main pending integration. Do not claim it again.
4. Use the [Game Lab guide](tools/game_lab/README.md) for **what works**, the [refinement checklist](tools/game_lab/refinement_checklist.md#proposed-implementation-priorities) for **agreed work and order**, and [IDEAS.md](IDEAS.md) for **future possibilities**, including movement. Read the relevant sections as needed. Example values in design notes are test cases, not the current contents of the library.

### Suggested first message for a new session

> Read SESSION_HANDOVER.md on the Game Lab beta and follow its linked project instructions. Check the current branch and Phase 1 progress. Walk me through how step 5 would work for Frostbite, including what happens when the type changes. Discuss only, no edits yet.

If the next request already asks for implementation, follow that request. Paul prefers to discuss one decision at a time with concrete examples. Keep “discuss” and “don't do anything” turns free of changes. When asked to record a decision, update the requested document. Build features in the beta when asked. Explain controls in plain language, including what changes for the player, defaults, reset, scope, Save and Cancel.

## Where to continue

RPG-147 completed Phase 1 steps 1–3. Resource kinds, editor navigation and layouts are separate. Shared property definitions supply defaults, limits, units, link targets and validation. Individual records support versioned migration. RPG-148 then reduced the sample library and verified the retained data. RPG-149 completed step 4. The inherited list model itself is unchanged.

### Step 5 — [Inheritance, duplicate sources and stacking](tools/game_lab/refinement_checklist.md#inheritance-duplicate-sources-and-stacking)

- **Today** a local list replaces the inherited list. Look at `lineage()`, `values()`, `links()` and `validate()` in [library.gd](game_data/library.gd) and `resolve()` in [armour.gd](game_data/armour.gd). Armour combines type and material entries unless a direct list takes precedence. Check editor writes as well as reads.
- **Goal** let a designer add, disable, override or restore one inherited entry while continuing to receive future changes from its sources. Preserve independent grants, sibling items and existing saved overrides. Decide how to represent older whole-list replacements before migrating them.
- **Test case** Great Axe grants Sharpenable and Heavy Hitter. Mithril grants Magical Affinity. On Frostbite add Frostbound, change one Sharpenable setting, disable Heavy Hitter and restore it. Add a later grant at the source. Check it reaches Frostbite after save and reload, and that other axes keep their own settings. Removing one source of a shared trait must leave the other source active.
- Start with supported data and isolated fixtures. Weapon materials and configurable trait parameters are later work. Use the existing armour type and material links to test two sources now. Keep the distinction between one active trait with multiple sources and independent numerical bonuses that can stack.

### Then follow the checklist

- **Step 6** covers [local and reusable entries](tools/game_lab/refinement_checklist.md#local-and-reusable-resources). Promote a local Ignite effect to a shared definition without changing its identity or triggering twice.
- **Step 7** adds separate draft checks, [confirmation and review](tools/game_lab/refinement_checklist.md#confirmation-and-review-history) and [Stage 2 of individual publishing](tools/game_lab/refinement_checklist.md#individual-publishing). Keep the data model first.
- **Later phases** cover calculations, gameplay resources, then the Game Data interface and creation flows. The planned Animation and AI & Behaviour tabs, Action Design under Animation and Chain Builder under Game Data are future changes. Keep movement work in the ideas backlog until requested.

## Protect the playable baseline

- **112 shared definitions** remain from 343. Keep all four axes (Iron, Steel, Executioner's and Frostbite), their settings, moves, skills, proficiency profiles and pools, all 16 registered animation variations and all underlying animation assets. Keep the Practice warrior, Erik and Gruk.
- Preserve the training dummy, the original sparring knight with its AI and weapon choices, NPC Testing and Encounter. All **34 NPC catalogue entries** were verified, including the Raider, Demon Imp and civilians. They use game scenes and the [NPC catalogue](tools/combat_lab_beta/npc_catalog.gd). The shared definitions folder alone cannot tell you which NPCs exist.
- Empty categories such as Materials, Armour types and Armour are intentional. Keep creation usable from an empty list. Use [test fixtures](tests/game_lab_fixtures.gd) for examples. The earlier beta on `paul/RPG-147-data-foundation` at `c175642` preserves the old library and pre-UUID converters. Importing that whole library would bring back the removed examples.
- Launch [Game Lab](tools/game_lab/game_lab.tscn) with F6 in Godot 4.8 or run `godot --path . tools/game_lab/game_lab.tscn` from the beta root. F5 opens the game. Game Data opens first, followed by Characters, Actions, Combos and Playtest. [Game Lab](tools/game_lab/game_lab.gd) uses [bridge.gd](tools/game_lab/bridge.gd) and reuses [Combat Lab beta](tools/combat_lab_beta/combat_lab_beta.tscn). Keep the [original Combat Lab](tools/combat_lab/combat_lab.tscn) available for comparison.

## Storage and publishing

**Working today**

- Save writes Git-tracked `game_data/definitions/<category>/<uuid>.tres` files. [Project storage](game_data/project_library.gd) discovers them on open or reload. Commit linked resources together. After merge and pull, teammates can reload them without publishing. Two people editing the same file may need to resolve conflicts.
- Preserve permanent definition UUIDs, references and move order. [ID mapping](game_data/definition_ids.gd) converts internal names to links on disk. [Record migration](game_data/definition_migrations.gd) currently treats a missing record version as 0 and upgrades it to 1. The backup and snapshot format is version 7. Keep untouched files unchanged. [Private backups](game_data/definition_store.gd) are separate from project data. Use the previous beta for raw JSON conversion.
- **[Publish one definition](tools/game_lab/README.md#publish-one-definition)** opens a [review panel](tools/game_lab/publish_panel.gd) for the selected saved entry. Filter by state or NPC settings. Review old and new values, publish prerequisites one at a time, publish changes or restore a saved working copy after confirmation. The [publication service](tools/game_lab/publication.gd) follows published dependencies and leaves newer drafts out. It validates against the proposed game data and checks for stale files.
- Published resources use `game_data/published/<category>/<uuid>.tres` with the same permanent IDs as their working copies. [Game rules](game_data/game_rules.gd) load the [published library](game_data/published_library.gd) on the next launch. An empty set uses original game values. A populated version 7 [old snapshot](game_data/published.tres) is a fallback only until individual files exist. **Migrate snapshot** splits that snapshot without taking any working edits. The checked-in snapshot was empty. No game content was published in RPG-149.
- Commit a migrated set together. Rebinding the game axe can change two published files. Gameplay still consumes only bound axe light, heavy and overhead damage and timing plus supported Raider and Imp overrides. Publishing alone does not add items to inventories or implement new mechanics.

**Agreed design, still pending**

- Stage 2 adds confirmation history, publishing several entries together, resolving dependencies as a group, inherited impact reports, rollback to earlier revisions and unpublishing. Stage 1 can only publish one definition at a time. New mutually dependent records need their cycle broken first.
- See the [publishing examples](tools/game_lab/refinement_checklist.md#individual-publishing) for comparing and restoring Frostbite, checking Freezing → Frozen, avoiding silent publication of shared Heavy Attack changes and reporting inherited changes. Of 12 weapons, 9 inherit Great Axe's damage change from 100 to 120 and 3 keep their overrides.

## Verification and Git workflow

RPG-149 passed 19 headless suites, including the new publication checks, and the optional baseline comparison. The panel was also checked in a rendered Godot run. Export presets and templates were unavailable, so verify resource discovery in a packaged build before release. RPG-148 also ran a one-time comparison of retained definitions, resolved axe settings, character stats and NPC entries. Some scene tests reported Godot resource leaks at shutdown. Inspect script errors and each suite's completion message as well as the exit code. The comparison used local scratch files under `.godot/`. Use the committed checks below on a fresh checkout.

Run from the beta project root. If `godot` is unavailable on Paul's machine, the Godot 4.8 console executable was at `$HOME\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`. Import assets on a fresh checkout, then run relevant suites and the smoke test.

```powershell
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/game_data.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_foundation.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_storage.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_publishing.gd
godot --headless --path . --fixed-fps 60 --script tests/smoke.gd
```

- On an **unedited RPG-148 library only**, append `-- --verify-baseline` to the storage command to compare project data and axe moves against the recovery library. Intentional content changes can make that comparison fail.
- The other 14 suites under `tests/` are `game_lab`, `game_lab_armour`, `game_lab_weapons`, `game_lab_proficiency`, `game_lab_animations`, `combat_lab`, `combat_lab_beta`, `combat_lab_library`, `combat_lab_config`, `combat_lab_playtest`, `combat_lab_sparring`, `combat_lab_npcs`, `combat_lab_encounter` and `parry_lab`. Use the same command with the corresponding `.gd` file. Verify networked changes on two instances.
- For a new task, follow [AGENTS.md](AGENTS.md). Sync main, check dependencies, push the claim to main and branch from updated main. If main still lacks the beta, bring the latest verified beta into the **new feature branch** and preserve task claims. Use a separate worktree when needed. Check `git status --short` and `git diff --cached --check` before committing. Push the feature branch. **Merging into main requires explicit approval.**
- Refresh this handover at major milestones with the latest branch, completed work, next priority, checks and unresolved issues.
