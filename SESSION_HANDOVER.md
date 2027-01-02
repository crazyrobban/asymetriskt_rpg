# Game Lab session handover

**RPG-262 · Item definitions.** Open [Game Lab](tools/game_lab/game_lab.tscn) from `paul/RPG-262-items`. Follow the [item walkthrough](tools/game_lab/item_definitions.md) and [checklist](tools/game_lab/refinement_checklist.md#rpg-262-item-definitions). Under **Game Data → Items → Item definitions → Weapons**, Frostbite inherits 117 slashing damage directly from Great Axe. It retains Frost nova. Freeze on parry is deferred until the Traits editor. Erik, Gruk and the Practice warrior carry Frostbite. Erik has 90 in Great Axes. Extra sample weapons live in private test fixtures.

**Resume here.** Discuss interconnectedness and navigation before redesigning the type editor. Pin [Calculation](docs/screenshots/game-lab-items-pinned.png), follow the type, change its damage, return and try a local override. Compare the inheritance chain with the history path. Then continue the specialist editor pipeline with Modifiers and Conditions. Keep Triggers before Effects. Workspace stages 5 and 6 and cleanup remain separate.

**Migration.** The original worktree and verified pre-migration backup remain separate. Keep Paul’s local Frost condition and type review out of the committed starter. Run baseline verification on a clean checkout. Use [the item regression](tests/game_lab_items.gd) for an isolated walkthrough. The published game data stays unchanged.

**Verification.** Godot 4.8 imported cleanly. All 38 Game Lab suites, the game data baseline and smoke passed without logged warnings, errors or leaks. OpenGL at 1280 × 720 passed the item, workspace, Library and weapon navigation walkthroughs. The published resource matched the recovery copy.

## Previous workspace milestone

**RPG-244 · Shared editor workspace, stages 1–4.** Start [Game Lab](tools/game_lab/game_lab.tscn) on the feature branch below. Read the [Frostbite walkthrough](tools/game_lab/shared_workspace.md), [workspace checklist](tools/game_lab/refinement_checklist.md#rpg-244-shared-workspace) and [repository rules](AGENTS.md). Use **Game Data → Items → Item definitions → Weapons → Frostbite**. Change Damage, pin Calculation, begin a requirement, browse Stats and return. Open a shared condition through Core. **Unfinished** lists work across owners. Review the selected drafts before closing. A saved draft persists on disk. Completion also confirms values. Publication remains an explicit separate operation.

**Earlier plan** review the integrated workspace before continuing the specialised editor migrations. Start with Modifiers, including creation shortcuts that preselect compatible settings and preserve entered values. Review Conditions next. Keep Triggers before Effects. Stages 5 and 6 and the final cleanup branch remain open. The existing specialist creation flows and inspection tools still have callers. The shared calculation panel covers weapon damage. Session recovery after closing is deferred.

Godot 4.8 passed 37 Game Lab suites plus the game data baseline and smoke checks. The workspace, Library and weapon navigation also passed at 1280 × 720 with OpenGL. Check the [damage comparison](docs/screenshots/game-lab-workspace-damage.png), [shared condition](docs/screenshots/game-lab-workspace-shared-condition.png) and [unfinished work](docs/screenshots/game-lab-workspace-review.png).

Run the [workspace regression](tests/game_lab_workspace.gd) in an isolated library. It covers interrupted edits, linked previews, saved files, dependency conflicts, completion and publication isolation. Keep local drafts out of baseline commits. Paul's previous worktree has an untracked Frost condition. Preserve it separately from the checked-in fixtures.

## Earlier Game Lab work


**RPG-243** brings the [shared Library](tools/game_lab/README.md#navigation-panels) to Game Data. Launch the scene without arguments. Try [Core → Traits](docs/screenshots/game-lab-library-traits.png), expand **How is this built?** and follow **Modifiers**. Add the actual modifier on its owner. Open **Items → Item definitions → Weapons → Frostbite**, change a value and use **About weapons**. Close it and check the draft. RPG-244 now keeps unfinished workspace edits in memory when switching categories. See the [six stages](tools/game_lab/refinement_checklist.md#rpg-243-shared-library).

The [catalogue](tools/game_lab/library_catalog.gd) covers 40 categories. The five planned pages are hidden until **View → Show planned categories** is enabled. Modifiers is a reference page. Existing editors retain their own forms. No resource migration, gameplay, publication or pool replacement is part of this change.

Godot 4.8 passed all 36 Game Lab suites, the game data baseline and smoke checks for RPG-243. The [Library](tests/game_lab_navigation.gd) and [weapon](tests/game_lab_weapon_navigation.gd) walkthroughs also passed at 1280 × 720 with OpenGL. The Library test checks all 40 categories, including empty lists, draft protection, filters, pinned panels, About, reference links and returning from Characters. Navigation leaves the isolated definitions unchanged.

**RPG-243 follow-up** Try [Frostbite’s requirements](tools/game_lab/README.md#condition-editor-walkthrough-rpg-206) with Erik. Review the [remaining checks](tools/game_lab/refinement_checklist.md#remaining-checks-with-other-systems) before discussing Statuses. Keep Triggers before Effects.

RPG-208 implements the [navigation checklist](tools/game_lab/refinement_checklist.md#navigation-panels-across-game-lab) for Weapons. Launch without arguments to try the full path. Choose **Weapons** in the [Library](docs/screenshots/game-lab-weapon-library.png), then select **Iron great axe** from the [filtered list](docs/screenshots/game-lab-weapon-choose.png). The [editor](docs/screenshots/game-lab-weapon-navigation.png) opens only after selection. Use the far-left vertical strips **Open Library** and **Choose a new weapon** to toggle panels. Pin the weapon list to [compare Damage](docs/screenshots/game-lab-weapon-navigation-filtered.png) across entries. Fold Properties, Abilities and Additional independently.

RPG-207 integrated the weapon editor into Game Data. **Library tools** returns to inspection and publishing. The [navigation test](tests/game_lab_weapon_navigation.gd) sends pointer clicks to the actual list and saves to a private library.

RPG-208 passed 35 Game Lab suites, the game data baseline and smoke checks in Godot 4.8. The 1280 × 720 OpenGL walkthrough also passed. It uses 20 extra weapons in a private library to check that the list keeps its position when switching, saving and returning from Armour. Keep testing through the actual list so the checks cover selection, filters and the prompt for unsaved changes.

RPG-206 adds a compact and expanded Condition editor, calculated comparisons, matching equipment counts, temporary examples, validation links and reversible local edits. Try **Weapons → Frostbite → Requirements → + Add requirement**. Set 15 Strength and confirm. Edit to 25 and try Erik with a temporary 18. The [comparison](docs/screenshots/game-lab-condition-comparison.png) should show the old rule passing and the new rule missing 7 points. Cancel to leave the original draft unchanged.

The [rules](tests/game_lab_condition_rules.gd) and [workflow](tests/game_lab_condition_workflow.gd) tests cover the editor and an isolated publication. Automatic weapon examples include other equipment and exclude the candidate’s own bonuses. The live equip policy, status history, cooperative event participants and per-tick sampling still belong to their consumers. Preserve the existing shared conditions and use local checks by default.

RPG-205 completed the [modifier editor workflows](tools/game_lab/refinement_checklist.md#rpg-205-modifier-workflows). Try the [range example](tools/game_lab/README.md#add-frost-damage-to-the-iron-great-axe), a [conversion with an unchanged total](docs/screenshots/game-lab-modifier-conversion.png) and [disabling a prerequisite](docs/screenshots/game-lab-modifier-disabled.png). A saved disabled modifier keeps its identity. Example inputs, unconfirmed value methods and removal history stay temporary. Live equipment, multiplayer permissions and trait activation still need integration tests.

RPG-206 passed 34 Game Lab suites, the game data baseline and smoke checks in Godot 4.8. Both condition UI suites passed at 1280 × 720 in OpenGL. The final inheritance safeguard also passed the condition workflow, shared condition editor, weapon design, weapon builder and cleanup suites. No warnings or errors appeared in the checked logs. Restoring inherited requirements keeps local additions. Resetting a legacy replacement list requires confirmation.

Follow the [editor completion checklist](tools/game_lab/refinement_checklist.md#editor-completion-order) in order. Continue with Statuses → Triggers → Effects → Traits → Weapons → Armour → Accessories → Skills.

RPG-172 fixed the Game Lab shutdown reports. Before the fix, Game Lab started with 245 detached nodes. The count stayed at 245 over five visits to the Iron Great Axe. Inherited preview scenes created spare fighters and equipment before the final script took over. Playtest also created spare footstep and weapon audio nodes. Both now wait until the scene is ready. The stacking preview creates its report only when drawing it.

The [cleanup regression test](tests/game_lab_cleanup.gd) checks startup, five open and cancel cycles, Playtest, return to Game Data and teardown without ever opening the stacking editor. It passed headless and in OpenGL with zero additional detached nodes. Direct Iron Great Axe and Playtest launches and the modifier and weapon UI tests exited cleanly on Godot 4.8. Check the shutdown log as well as the exit code.

Updated 2027-01-01. The [RPG-171 redesign](tools/game_lab/README.md#review-a-change-before-confirming) adds manual groups, target-specific choices, compact actions, calculation settings, inspection and temporary examples. Follow [designer control](tools/game_lab/README.md#designer-control) during each remaining editor review. Try [Groups](tools/game_lab/README.md#manage-manual-groups) and [skill targeting](tools/game_lab/README.md#choose-who-receives-a-modifier). Publication remains separate. These notes supersede earlier references to the generic Advanced and Targets panels.

RPG-171 adds the [local modifier editor](tools/game_lab/README.md#change-a-modifier-on-one-weapon) to the RPG-169 weapon editor. Use **Game Data → Items → Item definitions → Weapons → Iron great axe → Modifiers → + Add modifier**. Try **Base Damage**, increase by 10% and confirm. Edit again and compare 15% and 20% against the same 88-point opening value. **Cancel** returns to 88. Save writes the owner and any new stat binding. Publishing remains separate.

Try [both modifier workflows](tools/game_lab/README.md#add-frost-damage-to-the-iron-great-axe) on a fresh Iron great axe. Choose **Frost damage → Add points → Range** for 4–10. Then choose **Filters → Increase by percentage** before picking **Frost damage** and enter 50. Stats and Damage both show 86–95. Remove the points to see the percentage become inactive. A direct modifier can introduce a type through points, conversion or additional damage. Penetration still comes from traits.

At RPG-171 the working library had 109 editable definitions and no starter modifiers. Gruk keeps his class, race and traits. His starting Strength is 10, carry capacity 50, attack speed 100 and damage bonus 0. Existing backups and published data remain separate. Use the [isolated fixtures](tests/game_lab_modifiers.gd) for examples.

[Inherited modifiers and traits](tools/game_lab/README.md#inherited-modifiers-and-traits) are read-only at the receiving weapon. Disable a whole grant by source. Re-enabling uses the current source value alongside local additions. Creating a variant adds a second trait. Existing property overrides still work.

[Stats and Damage](tools/game_lab/README.md#compare-weapon-damage-in-stats-and-damage) share the damage report with attack inspection. Damage retains origin through conversion and gain. Excess conversion splits proportionally. Range previews use endpoints. A consumer can supply its random stream for a roll. The game’s published bindings remain separate.

Review the [trait readiness checks](tools/game_lab/refinement_checklist.md#before-creating-game-content) before creating production content. New modifiers use numerical changes and target filters only. Keep the optional trait-wide condition, simultaneous groups, triggered actions, status lifetimes and live allied permissions with their respective systems. Keep the beta available for testing. Complete traits before authoring production content. Phase 2 Step 12B.2 and the architecture audit remain open.

Review the [17 decisions](tools/game_lab/modifier_editor_scope.md) and [acceptance checks](tools/game_lab/refinement_checklist.md#modifier-editor-acceptance-checks). The earlier RPG-169 and RPG-158 notes below describe their original releases. The RPG-171 walkthrough supersedes their shared modifier and local override controls.

RPG-171 verification on Godot 4.8 covered 30 Game Lab suites, the data baseline and smoke checks, and a 1280 × 720 OpenGL walkthrough. Isolated publication tests leave the project release untouched. See [property search](docs/screenshots/game-lab-weapon-modifier-search.png) and [the comparison](docs/screenshots/game-lab-weapon-modifier-edit.png).

## Start here

1. Open the **Game Lab beta** worktree. On Paul's machine it is `..\rpg-262-items` beside `asymetriskt_rpg`. Run `git worktree list`, `git status --short --branch` and `git log -1 --oneline` to check the location and any local edits. The original checkout had local changes including `project.godot` and import files. Leave them intact.
2. Use [paul/RPG-262-items](https://github.com/crazyrobban/asymetriskt_rpg/tree/paul/RPG-262-items). It includes RPG-244 through `9bfec59` and the RPG-262 claim `1aa2e79`. Fetch and check ancestry before starting a new task.
3. Read [AGENTS.md](AGENTS.md) for repository rules and [TASKS.md](TASKS.md) for claims and dependencies. RPG-262 is marked Done on the feature branch and In progress on main pending integration. Do not claim it again.
4. Use the [Game Lab guide](tools/game_lab/README.md) for **what works**, the [refinement checklist](tools/game_lab/refinement_checklist.md#proposed-implementation-priorities) for **agreed work and order**, and [Game Lab ideas](tools/game_lab/IDEAS.md) for **future possibilities**, including movement. Treat example values as test cases. Check the library for current values.
5. During Game Lab discussions, “add to ideas” means update the English Game Lab board. Keep gameplay on the [Swedish general board](IDEAS.md). For mixed ideas, split the gameplay rule from its editor or test proposal and cross-link them.

### Suggested first message for a new session

> Read SESSION_HANDOVER.md on paul/RPG-262-items. Let’s review how Frostbite and Great Axe connect in the editor and discuss navigation before implementing anything.

If the next request already asks for implementation, follow that request. Paul prefers to discuss one decision at a time with concrete examples. Keep “discuss” and “don't do anything” turns free of changes. When asked to record a decision, update the requested document. Build features in the beta when asked. Explain controls in plain language, including what changes for the player, defaults, reset, scope, Save and Cancel.

## Where to continue

RPG-147 completed Phase 1 steps 1–3. Resource kinds, editor navigation and layouts are separate. Shared property definitions supply defaults, limits, units, link targets and validation. Individual records support versioned migration. RPG-148 then reduced the sample library and verified the retained data. RPG-149 completed step 4. RPG-150 completed step 5. RPG-151 completed step 6. RPG-152 completed step 7. RPG-154 completed step 8. RPG-156 completed step 9. RPG-157 completed step 10. RPG-158 completed step 11. RPG-162 completed step 12A. RPG-163 completed step 12A.1. RPG-166 completed Step 12B. RPG-167 reviewed the wording in Step 12B.1.

### RPG-169 weapon editor

Use `godot --path . tools/game_lab/game_lab.tscn -- --frostbite`. See the [editor checklist](tools/game_lab/refinement_checklist.md#weapon-editor-navigation) for outstanding work. [The regression test](tests/game_lab_weapon_design.gd) uses an isolated library, including the example material and traits shown in the guide. It checks all three routes to adding effects, shared sources, independent variants, nested requirements, saving, reopening and cancelling. Impact and Defence are read-only weapon overviews. Expand an outcome or rating for its source and meaning. Check the worked examples under the table. Three impact outcomes and the combat use of defence ratings are marked planned. Edit grants in Traits and assignments in Skills. All weapon penetration now belongs to traits. Click a source in **Damage → Penetration from traits** to inspect or adjust exposed values. The test covers flat points, percentages, linked damage types, independent resets and conversion of older drafts. No combat penetration calculation has been added. The on-kill check exercises the stat engine directly. It does not simulate a combat round.

Godot 4.8 passed all 29 Game Lab suites, the game smoke test and a 1280 × 720 OpenGL walkthrough. Several UI runs still report leaked resources at shutdown. Inspect the detached model and torch nodes and a Control during a separate cleanup. No published definitions changed.

### Individual list inheritance

- [Inheritance](game_data/inheritance.gd) resolves grant sources and filters for linked lists. Inherit all is the default. Inherit selected keeps current active grants. Preview mode changes before applying them. Existing arrays in fields retain their replacement semantics until reset. New edits live in entries. The UUID codec converts additions and patch targets. Filter and source IDs are already UUIDs and may outlive their grants.
- [Tests](tests/game_lab_inheritance.gd) exercise Frostbite, armour with type and material, real numeric fields on effects and modifiers, backups, conflict handling and publication. The original tests used 112 shared files. Weapon materials can supply tags and traits, scale weight and base damage, and set base durability. Exposed trait and effect numbers can vary per weapon.
- The existing pickers use per-entry edits. [Selective resets and source comparisons](tools/game_lab/inheritance_changes.gd) are available to code. The [agreed interface](tools/game_lab/refinement_checklist.md#agreed-inheritance-controls-after-rpg-150) still needs controls, indicators and review history. Test Save, Cancel and individual resets when building it.

### Local and reusable entries

- [Entry model](game_data/local_entries.gd) stores owner-scoped uses in `local_entries`. A slot keeps its @UUID across reorder and promotion. Shared targets resolve through the normal UUID codec. Duplicate copies local subtrees with fresh IDs. Make local copies effective settings. Reusable saves go through the desk persistence callback before changing the draft link.
- [Focused checks](tests/game_lab_reusable.gd) cover seeded Ignite rolls, conditions, local triggers, modifiers, overrides, orphan handling and isolated publication. Ignite uses periodic damage. Independent statuses are step 14. [Storage tests](tests/game_lab_storage.gd) check cancellation and shared-save warnings in the existing editor.
- [Change checks](tools/game_lab/entry_impact.gd) compare effective uses for effects, modifiers, conditions and triggers. Keep metadata-only and fully masked edits quiet. Modifier creation, promotion and detachment are available. Other resource editors have further interface work planned. See the [agreed decisions](tools/game_lab/refinement_checklist.md#agreed-local-entry-behaviour-rpg-151). No designer accounts or override permissions.

### Stat ownership

- [Try the Frostbite and Erik preview](tools/game_lab/README.md#stats-on-weapons-characters-and-skills-rpg-154). The [example screenshot](docs/screenshots/game-lab-stats.png) uses an isolated +20 wielder bonus. The original Erik still uses his steel great axe. Frostbite has 100 base damage and Heavy costs 24.
- [Shared rules and owner resolution](game_data/stat_owners.gd) use optional stat_config and stat_entries dictionaries. The [editor tab](tools/game_lab/stat_editor.gd) creates shared bindings on demand. New stats are Universal on Characters by default. The baseline at this step was 112 definitions. No approvals or published data were written to the project.
- [Stat ownership tests](tests/game_lab_stats.gd) cover conflicting grants, inheritance, effective limits, corrections, reload and publication. [Editor tests](tests/game_lab_stats_ui.gd) check the controls. Step 8 splits Item and Wielder recipients. Extended conditions, common temporary calculations and stacking profiles remain in steps 10–12.

### Modifier targets and shared flags

- [Try the Frostbite walkthrough](tools/game_lab/README.md#target-one-attack-rpg-156). The [matcher](game_data/modifier_targets.gd) uses stable UUID selectors, independent grant identities and slot keys. The [editor](tools/game_lab/modifier_editor.gd) stages changes separately. Test selection, inherited overrides and combined preview independently.
- [Outstanding work](tools/game_lab/README.md#outstanding-work) replaces nested resource editors. [Flags](game_data/work_flags.gd) belong to draft definitions. [The board](tools/game_lab/work_board.gd) groups requests by kind and proposed name. Keep linking explicit, undoable and separate from publishing. Everyone shares flags. Personal reminders remain an idea.
- The example modifier and flags exist only in tests and screenshots. Decision 17 changes the starter inventory during modifier editor implementation. Published game support is still limited to existing game consumers. The preview can model incoming effects. A full two-combatant effect pipeline, independent statuses and inventory activation are future work.

### Conditions and tags

- [Try the condition editor](tools/game_lab/README.md#conditions-and-tags-rpg-157). See [conditions](game_data/condition_tree.gd), [property reads](game_data/condition_values.gd), [event timing](game_data/condition_timing.gd) and the [tag library](game_data/tag_library.gd). Local condition edits use stable node IDs, including selected-only groups. UUID references must participate in publication, review and replacement.
- Keep the [quick preview](docs/screenshots/game-lab-condition-preview.png) read-only. Interactive simulation, overrides, history and transfer belong to the [future Playtest tools](tools/game_lab/refinement_checklist.md#playtest-simulation-and-debugging). Tag hierarchy and nested editors stay in Game Lab Ideas.
- Conditions read pre-modifier inputs. Preserve unknown values under negation. The supported axe Playtest responds to live stamina. Only explicit character targets supply target data. The game loads the bound axe's weapon and skill conditions without live actor or enemy context. Keep the 112 original definitions unchanged.

### Unified calculations (RPG-158)

- [Try the Strength walkthrough](tools/game_lab/README.md#stat-calculations-rpg-158) with [Frostbite](docs/screenshots/game-lab-scaling.png). Review [the comparison and tooltip](docs/screenshots/game-lab-calculations.png). These screenshots use isolated data. The original 112 definitions remain unchanged.
- The [calculator](game_data/stat_calculation.gd) resolves one modifiable base, flat points, summed percentages, explicit multipliers, legacy fixed overrides, final points, operation limits, gameplay rounding and stat limits. Display decimals are separate. A permanent +20% and a temporary +20% on 100 yield 140. Negative bases win, then forced replacements within the same type, then ordinary strength. Latest forced application wins with stable grant identity for ties.
- The [dependency evaluator](game_data/stat_graph.gd) reads Base, Persistent or Effective from the same owner, wielder or weapon. Use separate grants for multiple inputs. Circular calculated reads block publication. Static inspection includes dependencies, inactive and suppressed reasons, optional sample effects and read-only comparisons. Player-facing text is a preview. Leave interactive timelines and value-change triggers for later work.
- Record schema v7 uses optional fields, with the original fixed Override retained. Existing grants remain individually removable. Save, approval and publication remain separate.

### Formula engine (RPG-162)

- Try [Calculations → Formulas](tools/game_lab/README.md#formula-engine-rpg-162). Start with **Diminishing returns**, ask for 10% protection at 100 armour with an 80% maximum and open the [worked example](docs/screenshots/game-lab-formula-steps.png). Keep a curve and change the rating to [compare results](docs/screenshots/game-lab-formula-graph.png).
- The [14 templates and formula links](game_data/formula_library.gd) use the [shared numeric evaluator](game_data/formula_math.gd). The visual and expression editors share the same grammar. Each formula accepts one dynamic input plus named numeric parameters. One modifier can use a fixed input or a stat, select a shared formula, override its parameters or keep a local copy. Drafting, saving and publication remain separate.
- Record schema v8 adds optional links. Existing scaling stays intact. The bound gameplay axe still lacks live wielder stats. The [Erik and Frostbite example](docs/screenshots/game-lab-formula-modifier.png) uses an isolated library. No checked-in content was published.
- Revisit the template selection once gameplay systems are in place, alongside the team's [override review](tools/game_lab/refinement_checklist.md#final-team-review).

### Shared selections (RPG-163)

- Try **Game Data → Organisation & Targeting → Selections**. Follow the [Frostbite example](tools/game_lab/README.md#shared-selections-rpg-163) and [editor screenshot](docs/screenshots/game-lab-selections.png). Inside a modifier, create a local selection, promote it or adjust a link. Returning to the inherited setting clears the override. Apply, Save and Publish remain separate. Test data stayed under `.godot/`.
- [Shared rules](game_data/selection_rules.gd) evaluate candidate definitions. A modifier's limit applies across its library of that kind. Automatic uses inherited base values. Condition Source is the candidate. Missing context stays unavailable. Existing activation and move slot restrictions still apply. Record schema v9 adds optional selection links. Older modifiers keep their scope. Keep runtime targets and grant identities separate from definition identity.
- Use the [seven scope questions](AGENTS.md#scope-review-for-shared-mechanics) for future shared mechanics. Track spatial queries, event contexts, live selection updates and other dependencies in [selection and targeting](tools/game_lab/selection_and_targeting.md#checks-for-later-consumers).

### Stacking groups (RPG-166)

Follow the [guide](tools/game_lab/README.md#stacking-groups-rpg-166) and [example preview](docs/screenshots/game-lab-stacking.png). Three example Chilled stacks add up to 45%. A separate 40% Frostbound slow adds 10 points at quarter strength. The result is 55%. Change the group settings, compare the same inputs and cancel without saving. Examples remain outside definitions.

[Stacking groups](game_data/stacking_groups.gd) match eligible continuous effects, use [shared calculations](game_data/stack_math.gd) and apply one result per group. Existing effects retain their own timers and stack counts. Unmatched effects retain their previous calculations. A target's modifiers can change permitted numerical settings. Callers must supply the affected target's context for enemy modifiers. Status instances, reapplication and reactions remain future work.

### Then follow the checklist

- Follow the [shared terminology](tools/game_lab/terminology.md) and [wording checks](tools/game_lab/README.md#wording-review) for future editors. Keep the [independent walkthrough](tools/game_lab/wording_audit.md#independent-walkthrough) open until a new tester has tried it.
- Agreed authoring direction for future steps. Create effects locally by default with optional promotion. Statuses, traits and skills created inline have independent definitions. Allow selected per-use settings. Decide how to migrate legacy timed effects before moving any behaviour. Keep character-specific runtime state separate from definitions.
- Next, discuss [Step 12B.2](tools/game_lab/refinement_checklist.md#save-matching-rules-as-a-reusable-selection) for stacking group filters. Then continue with **12C** for reusable calculation profiles. In Phase 3 use [Step 13 events](tools/game_lab/refinement_checklist.md#step-13-status-and-stack-events) and [Step 14 lifecycle checks](tools/game_lab/refinement_checklist.md#status-stacking-and-reapplication) to distinguish reaching maximum stacks from applying Chilled again while full. Test Shattering Ice at both three and five stacks.
- Complete the [Phase 1 and 2 audit](tools/game_lab/refinement_checklist.md#phase-1-and-2-audit) before Phase 3.
- **Later phases** cover calculations, gameplay resources, then the Game Data interface and creation flows. The planned Animation and AI & Behaviour tabs, Action Design under Animation and Chain Builder under Game Data are future changes. Keep [movement experiments](tools/game_lab/IDEAS.md#movement) in the ideas backlog until requested. Compare equivalent workflows in Phase 4 and [review all Game Lab interfaces](tools/game_lab/refinement_checklist.md#final-team-review) once the remaining screens are available.

## Protect the playable baseline

- Historical RPG-148 baseline. RPG-262 supersedes the earlier requirement to keep four axes in the live starter. See [item definitions](tools/game_lab/item_definitions.md).
- Preserve the training dummy, the original sparring knight with its AI and weapon choices, NPC Testing and Encounter. All **34 NPC catalogue entries** were verified, including the Raider, Demon Imp and civilians. They use game scenes and the [NPC catalogue](tools/combat_lab_beta/npc_catalog.gd). The shared definitions folder alone cannot tell you which NPCs exist.
- Empty categories such as Materials, Armour types and Armour are intentional. Keep creation usable from an empty list. Use [test fixtures](tests/game_lab_fixtures.gd) for examples. The earlier beta on `paul/RPG-147-data-foundation` at `c175642` preserves the old library and pre-UUID converters. Importing that whole library would bring back the removed examples.
- Launch [Game Lab](tools/game_lab/game_lab.tscn) with F6 in Godot 4.8 or run `godot --path . tools/game_lab/game_lab.tscn` from the beta root. F5 opens the game. Game Data opens first, followed by Characters, Actions, Combos and Playtest. [Game Lab](tools/game_lab/game_lab.gd) uses [bridge.gd](tools/game_lab/bridge.gd) and reuses [Combat Lab beta](tools/combat_lab_beta/combat_lab_beta.tscn). Keep the [original Combat Lab](tools/combat_lab/combat_lab.tscn) available for comparison.

## Storage and publishing

**Working today**

- Save writes Git-tracked `game_data/definitions/<category>/<uuid>.tres` files. [Project storage](game_data/project_library.gd) discovers them on open or reload. Commit linked resources together. After merge and pull, teammates can reload them without publishing. Two people editing the same file may need to resolve conflicts.
- Preserve permanent definition UUIDs, references and move order. [ID mapping](game_data/definition_ids.gd) converts internal names to links on disk. [Record migration](game_data/definition_migrations.gd) currently treats a missing record version as 0 and upgrades it to 10. The backup and snapshot format is version 7. Keep untouched files unchanged. [Private backups](game_data/definition_store.gd) are separate from project data. Use the previous beta for raw JSON conversion.
- [Review and publish](tools/game_lab/README.md#publish-one-definition) opens the [panel](tools/game_lab/publish_panel.gd) and [review dialog](tools/game_lab/review_dialog.gd). [Review records](tools/game_lab/definition_reviews.gd) live separately from definitions and game files. [Publication](tools/game_lab/publication.gd) validates the proposed set, checks stale files and applies the approved changes as a group. Use [the review tests](tests/game_lab_review.gd) for the Erik and Frostbite examples.
- Published resources use `game_data/published/<category>/<uuid>.tres` with the same permanent IDs as their working copies. [Game rules](game_data/game_rules.gd) load the [published library](game_data/published_library.gd) on the next launch. An empty set uses original game values. A populated version 7 [old snapshot](game_data/published.tres) is a fallback only until individual files exist. **Migrate snapshot** splits that snapshot without taking any working edits. The checked-in snapshot was empty. No game content was published in RPG-149.
- Commit a migrated set together. Rebinding the game axe can change two published files. Gameplay still consumes only bound axe light, heavy and overhead damage and timing plus supported Raider and Imp overrides. Publishing alone does not add items to inventories or implement new mechanics.

**Step 7 decisions and limits**

- The original 112 definitions started awaiting review. **Initial review** offers bulk confirmation. Tests use an isolated copy. No shared definition has been approved or published by this implementation.
- When unpublishing, update matching working references alongside the published ones. Preserve unrelated edits and flag divergent drafts. For example, Erik keeps his draft weapon if it already differs from Frostbite.
- Apply checks to supported fields. Future model, NPC-use and ammunition requirements need their own data when those features arrive. Keep named review history deferred.
- Require confirmation before publication. Distinguish required fields, suggested defaults and optional fields. Accept valid zeroes. Allow confirmation by field, group or definition and carry approved values through inheritance.
- Offer **Save draft** and **Save as complete** for gameplay edits. Reopen review only for effective changes. Allow batch review of affected inherited and calculated values without confirming unrelated local drafts.
- If the selected dependencies would make publication invalid, propose a revised set for explicit approval. Publish the approved changes together or leave everything unchanged.
- In the impact overview, let the designer replace or remove published references directly. Block unresolved references and confirm the complete change together. Keep Frostbite as an editable draft with its ID and review status intact. Leave its dependencies published and allow draft-only references. Defer [automatic replacement suggestions](tools/game_lab/IDEAS.md#automatic-replacement-suggestions).
- Use Git for earlier revisions and retain the existing restore-from-published workflow. Keep [in-app publication history](tools/game_lab/IDEAS.md#publication-history) and [designer profiles](tools/game_lab/IDEAS.md#designer-profiles) deferred. Leave named attribution out until Game Lab can identify the designer.
- See the [publishing examples](tools/game_lab/refinement_checklist.md#individual-publishing) for comparing and restoring Frostbite, checking Freezing → Frozen, avoiding silent publication of shared Heavy Attack changes and reporting inherited changes. Of 12 weapons, 9 inherit Great Axe's damage change from 100 to 120 and 3 keep their overrides.

## Verification and Git workflow

RPG-167 adds [wording checks](tests/game_lab_wording.gd) for all 34 categories, five tabs, example arithmetic, save guidance and calculation choices. See the [report](tools/game_lab/wording_audit.md) for verification and remaining usability work.

RPG-166 passed 38 headless suites and a separate storage baseline check on Godot 4.8. The [stacking calculations](tests/game_lab_stacking.gd) cover all ten methods, target modifiers, publication and matching. The [editor checks](tests/game_lab_stacking_ui.gd) exercise comparison, reset, cancellation, draft saving and reload. Verified the preview in OpenGL at 1280 × 720. Several scene tests still report resource and RID diagnostics at shutdown as on the previous beta.

RPG-163 passed 35 headless suites and a separate storage baseline check on Godot 4.8. The [selection tests](tests/game_lab_selections.gd) include draft validation, isolated publication and Erik's damage. The [editor tests](tests/game_lab_selections_ui.gd) cover local changes, reset, cancellation, promotion and reload. Verified the preview in OpenGL at 1280 × 720. Godot still reports resource and RID leaks on shutdown in several scene suites. The previous beta also reproduces these diagnostics.

RPG-162 passed 34 headless suites including the [formula evaluator and isolated publication](tests/game_lab_formulas.gd), [formula editor](tests/game_lab_formulas_ui.gd), baseline comparison and smoke test. Verified the library, modifier, graph and explanation at 1280 × 720 with OpenGL. Existing scene shutdown diagnostics about resources and RIDs remain.

RPG-158 passed 32 headless suites including the [calculation checks](tests/game_lab_calculations.gd) and [editor checks](tests/game_lab_calculations_ui.gd). The editor was also checked at 1280 × 720 with OpenGL. Scene tests still print Godot resource and RID diagnostics at shutdown. RPG-157 passed 30 headless suites including the unchanged baseline, [conditions](tests/game_lab_conditions.gd) and [condition editor](tests/game_lab_conditions_ui.gd). Checked the [editor](docs/screenshots/game-lab-conditions.png), preview and [tag library](docs/screenshots/game-lab-tags.png) at 1280 × 720. Verified the [modifier editor](docs/screenshots/game-lab-modifiers.png) and [Outstanding work](docs/screenshots/game-lab-work.png) in rendered runs at 1280 × 720. The settings restart test also passed without fixed FPS. The world effects test passed with a real OpenGL display. The rendered Stats tab was checked at 1280 × 720. RPG-152 also checked the rendered [Frostbite review](docs/screenshots/game-lab-review.png) and [unpublish overview](docs/screenshots/game-lab-unpublish.png). Export presets and templates were unavailable, so verify resource discovery in a packaged build before release. RPG-148 also ran a one-time comparison of retained definitions, resolved axe settings, character stats and NPC entries. Some scene tests reported Godot resource leaks at shutdown. Inspect script errors and each suite's completion message as well as the exit code. The comparison used local scratch files under `.godot/`. Use the committed checks below on a fresh checkout.

Run from the beta project root. If `godot` is unavailable on Paul's machine, the Godot 4.8 console executable was at `$HOME\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`. Import assets on a fresh checkout, then run relevant suites and the smoke test.

```powershell
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/game_data.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_foundation.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_inheritance.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_reusable.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_storage.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_publishing.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_review.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_review_ui.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_stats.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_stats_ui.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_targets.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_targets_ui.gd
godot --headless --verbose --path . --fixed-fps 60 --script tests/game_lab_weapon_design.gd
godot --headless --verbose --path . --fixed-fps 60 --script tests/game_lab_navigation.gd
godot --headless --verbose --path . --fixed-fps 60 --script tests/game_lab_weapon_navigation.gd
godot --headless --verbose --path . --fixed-fps 60 --script tests/game_lab_cleanup.gd
godot --headless --verbose --path . --fixed-fps 60 --script tests/game_lab_modifier_workflow.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_work.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_conditions.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_conditions_ui.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_condition_rules.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_condition_workflow.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_calculations.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_calculations_ui.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_stacking.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_stacking_ui.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_wording.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_selections.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_selections_ui.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_formulas.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_formulas_ui.gd
godot --headless --path . --fixed-fps 60 --script tests/smoke.gd
```

- On an **unedited RPG-148 library only**, append `-- --verify-baseline` to the storage command to compare project data and axe moves against the recovery library. Intentional content changes can make that comparison fail.
- The other 14 suites under `tests/` are `game_lab`, `game_lab_armour`, `game_lab_weapons`, `game_lab_proficiency`, `game_lab_animations`, `combat_lab`, `combat_lab_beta`, `combat_lab_library`, `combat_lab_config`, `combat_lab_playtest`, `combat_lab_sparring`, `combat_lab_npcs`, `combat_lab_encounter` and `parry_lab`. Use the same command with the corresponding `.gd` file. Verify networked changes on two instances.
- For a new task, follow [AGENTS.md](AGENTS.md). Sync main, check dependencies, push the claim to main and branch from updated main. If main still lacks the beta, bring the latest verified beta into the **new feature branch** and preserve task claims. Use a separate worktree when needed. Check `git status --short` and `git diff --cached --check` before committing. Push the feature branch. **Merging into main requires explicit approval.**
- Refresh this handover at major milestones with the latest branch, completed work, next priority, checks and unresolved issues.
