# Game Lab refinement checklist

## Designer control

The designer stays in control. A designer should be able to tell what they are editing, what they can do, how and why to do it, who else is affected, what changed, why something did not work and how to undo it without consulting a manual. This takes precedence over individual layout conventions.

Use plain language and relevant choices. Keep common tasks short. Make additional controls discoverable, explain automatic choices, show deliberate exceptions and provide selective reset. Show consequences before confirmation and keep cancellation safe. Give comparable controls consistent behaviour. Keep ownership visible and separate shared changes from local editing.

Use compact rows with **Edit**, a duplicate icon and a remove icon. Provide tooltips and keyboard access. Offer four levels of detail through visible instructions, short hints, read-only inspection and deliberate navigation to a dedicated editor. Preserve drafts and the return position. Use the same calculation, comparison and feedback services across editors. Each system explains its own results. Keep specialised tools independent.

### Usability check for every editor

Before marking an editor complete, try its common and exceptional paths without external documentation. Record any missing answers and revisit the design.

- What am I editing and who owns it?
- What can I do here?
- How do I do it?
- Why would I use this setting?
- What happens if I change it?
- What else will be affected?
- Can I tell [who has something, what granted it and what it affects](terminology.md#make-relationships-explicit) from the wording, even with details collapsed?
- Why isn't something working?
- How do I undo or reset my changes?

### Navigation panels across Game Lab

Use the [shared Library](README.md#navigation-panels) wherever a designer moves from a category through a list to an editor. The [weapon editor](README.md#try-the-frostbite-editor) uses the embedded editor route. Verify each applicable behaviour when integrating another editor. Keep navigation choices local to the session and separate from content, undo history and publication.

1. Start with the Library and a single prompt. Choosing a category collapses the unpinned Library and shows the entry list. Wait for an explicit choice even when only one result matches.
2. Choosing an entry collapses unpinned navigation panels and keeps the editor visible.
3. Keep two narrow, labelled vertical strips on the far left once editing starts. For Weapons, use **Open Library** and **Choose a new weapon**. Highlight the whole strip on hover. Click anywhere on it to open the panel and again to close it. Keep the current page and draft intact. Remove duplicate navigation buttons from the footer.
4. Allow either panel or both to stay pinned. Make the current state and how to unpin clear.
5. Remember pin and section preferences for the current session. A temporary view change preserves those choices.
6. Reopening a panel restores search, filters and scroll position. Filtering alone must leave the open draft intact.
7. Switching entries keeps the current editor section when available. Preserve unfinished work in the workspace and offer a way to resume it.
8. Give the Field Guide space automatically when it fits. When space is tight, let the designer show it and restore the previous layout.
9. Allow each editor menu group to collapse independently. Keep the current page open and show a change marker on collapsed groups with edits.

- [ ] Apply the relevant checks to each subsequent editor during its [completion review](#standard-editor-completion-process). Verify with a list long enough to scroll, a filtered list and a pending edit.

### Standard editor completion process

Use these seven checks for each editor. Record the tested owner, example, supported contexts and remaining gaps. See the [editor guide](README.md#editor-completion).

1. **First use.** Answer the usability questions above from the screen, including when a change is saved. Read similar fields out of order. Can you tell [what each one does](terminology.md#name-fields-by-their-role) from its label alone? Repeat after switching modes.
2. **Progressive disclosure.** Show essentials, then contextual consequences. Keep advanced configuration collapsed and detailed calculations available on demand.
3. **Visual consistency.** Pair colour with words, signs or icons. Distinguish beneficial and detrimental changes, errors, warnings, exceptions, links, disabled entries and unavailable choices. Check that labels, collapsed summaries and previews [describe the same relationship](terminology.md#make-relationships-explicit).
4. **Editing consistency.** Check Edit, Confirm, Cancel, Save, Publish, Reset, Disable, Re-enable, Remove, Undo and view-only inspection wherever applicable. Where both views exist, switch between compact and expanded editing mid-change and verify [one editing session across views](README.md#one-editing-session-across-views).
5. **Practical scenarios.** Try common and exceptional workflows with named entities. Include changes that indirectly affect another value.
6. **Technical acceptance.** Check shared calculations, identity, links, save and reload, isolated publication, cancellation and repeated visits. Check rendered controls at the supported size, keyboard access, error logs and shutdown. Treat unexpected warnings and errors as failures.
7. **Safeguards.** Remove unnecessary decisions by providing explained defaults. Reuse shared controls while keeping each specialist editor independently maintainable. Start with the simplest workflow that serves the task. Before adding a separate creation process, identify a concrete example the current workflow handles poorly.

For each editor migrated to the shared workspace, include the [retirement checks](#retiring-replaced-editors-and-workspaces) in technical acceptance. Record **Editor complete** for verified authoring and supported calculations. Record **Gameplay integration complete** only after testing the responsible gameplay consumers with live inputs.

### Shared design notes

- [ ] Offer optional **Design notes** consistently across Game Lab editors, including on local conditions and groups. Follow the [shared wording guidance](README.md#names-summaries-and-design-notes). Reuse the existing definition note field where applicable and preserve existing notes.
- [ ] Keep notes with their owner. Verify that editing a local note leaves shared definitions unchanged. Keep unfinished notes across compact and expanded views. Test Cancel, Confirm, Save and reopen. A blank note never blocks creation.
- [ ] Change a rule and check that its generated summary updates while the custom name and note stay intact. Verify that changing a note alone has no effect on evaluation or player-facing text. Keep design notes separate from outstanding work flags.

## Inheritance checks for every editor

- [ ] Review direct configuration, following a source, keeping assignments locally and saving as reusable in each suitable editor. Verify which changes propagate and that shared links survive. See [Frostbite](item_definitions.md).

- [ ] Apply the [two inheritance rules](README.md#inheritance-across-game-lab) to each field. Check a single slot assignment separately from its available skill pool.
- [ ] Show the source, local change, effective result and preview of restoring inheritance. Check that selective reset leaves unrelated edits intact.
- [ ] Disable and re-enable one inherited grant after adding a local one. Verify that both entries retain their own identities and that re-enabling uses the current source.
- [ ] Pin Frostbite, change Great Axes from 100 to 117 and save the type. Test inheritance, an unrelated unfinished edit, an unsaved override and a saved override. Explain which value changed and why. Separate damage by type from the saved versus draft comparison.

## RPG-262 item definitions

Review [Frostbite](item_definitions.md), the [ten safeguards](item_definitions.md#ownership-and-migration-safeguards) and [three release checks](item_definitions.md#three-release-checks) before changing other item types.

- [x] 1. Inventory references and verify a recovery copy before migrating.
- [x] 2. Keep Great Axe and Frostbite. Verify one direct type, stable IDs, 117 damage and independent duplication.
- [x] 3. Equip the three starter characters. Preserve Frost nova and remove Freeze on parry from Frostbite.
- [x] 4. Check Erik’s score of 90, shared and independent training, zero-score use and independent reward rules.
- [x] 5. Exercise direct assignments, optional reuse, source change, disabled slots, conditions, duplicate prevention and compatible animation pools.
- [x] 6. Check creation, editing, references and the [pinned result](../../docs/screenshots/game-lab-items-pinned.png) with and without an override.
- [x] 7. Check project storage, isolated fixtures, Playtest cleanup and publication isolation through [the actual workspace](../../tests/game_lab_items.gd).
- [ ] Resume editor refinement with navigation between type and item. Distinguish the inheritance chain from browsing history and offer a clear return path. Check shared definition labels and calculation explanations with the team.
- [ ] Apply these rules to armour and accessories during their editor reviews. Discuss progression, animation pool selection and live availability checks with their owning systems.

## RPG-244 shared workspace

Use the [18 safeguards and three additional checks](shared_workspace.md#implementation-and-safeguards) for every migration. Repeat the [workspace test](../../tests/game_lab_workspace.gd) through Game Data with a private library.

- [x] Stage 1. Share Library navigation, owner and scope, commands, filters, focus and return paths. Keep specialised controls in the content area.
- [x] Stage 2. Suspend and resume unfinished weapon edits, local modifiers and conditions. Review unfinished work on close and guard incompatible undo.
- [x] Stage 3. Share Information, Changes, Problems and Reminders. Pin a definition or follow the editor. Compare saved weapon damage with current and temporary dependency edits.
- [x] Stage 4. Separate local application, draft saving, completion and publication. Test selected owners, external changes, unresolved conflicts and explicit resolution.
- [ ] Stage 5. Continue specialised editor migrations. Start with Modifiers and the agreed creation shortcuts, then Conditions. Test both direct and owner-based workflows.
- [ ] Stage 6. Complete the cross-editor review and [retirement checks](#retiring-replaced-editors-and-workspaces). Keep the final cleanup on its own branch.

## Editor completion order

Finish one editor at a time. Use the [usability check](#usability-check-for-every-editor) for each editor. The numbered system roadmap below tracks dependencies separately.

- [x] **Errors and warnings** — RPG-172 fixed detached fighter models, equipment, Playtest audio and the unused stacking preview control. Verified clean exits in the modifier and weapon UI tests and direct scene launches. The [cleanup regression test](../../tests/game_lab_cleanup.gd) covers five Iron Great Axe visits and a trip to Playtest and back.
- [x] Modifiers — [RPG-205 editor checks](#rpg-205-modifier-workflows) complete. Track gameplay integration separately.
- [x] Conditions — [RPG-206 editor checks](#14-verify-the-condition-editor) cover the supported authoring workflows. Track live gameplay and team review separately.
- [ ] Statuses
- [ ] Triggers — [cooperative event triggers](#cooperative-event-triggers) and [status and stack events](#step-13-status-and-stack-events)
- [ ] Effects
- [ ] Traits
- [ ] Weapons
- [ ] Armour
- [ ] Accessories
- [ ] Skills
- [ ] Complete the [dedicated cleanup and baseline review](#retiring-replaced-editors-and-workspaces) after the editor migrations.

### Retiring replaced editors and workspaces

**During each migration**

- [x] Establish the shared workspace in RPG-244. Track migration separately from earlier authoring checks, including for Modifiers and Conditions. Keep each existing editor available until its replacement covers the required workflows.
- [ ] Map every way to reach the old editor. Verify creation, editing, local and shared uses, direct links and returning to an unfinished parent draft. For example, open a condition from the Library and from Frostbite’s Requirements. Check that both paths reach the intended editor with the correct scope.
- [ ] Trace dependencies before removing code. Preserve shared calculations, validation, gameplay consumers, saved definitions, UUIDs and published data. Move any still-needed functionality out of the old interface first.
- [ ] Run regression checks before and after each significant removal. Remove obsolete routes and code used only by the retired editor. Update tests, screenshots and documentation. Record any remaining dependency and what must migrate before it can be removed.

**After the editor pipeline**

- [ ] Create a dedicated cleanup branch from the latest integrated Game Lab work. Review remaining legacy workspaces, duplicate controls and logic, temporary compatibility paths and unused scripts, scenes and resources. Verify remaining callers and data dependencies before removal.
- [ ] Exercise the full Library, editor transitions, save and reload, isolated publication and Playtest. Run the Game Lab, game data and smoke suites. Compare against the pre-cleanup results and check for missing resources, broken links, errors and warnings.
- [ ] Record the verified baseline commit, test results and any retained compatibility requirements in the session handover. Use Git history to revisit retired implementations.

### Resources — future editor discussion

The editor order is still open for Resources. Use the existing stat and modifier systems for resource definitions. Characters, items and other entities can have resources.

- [ ] Compare Erik’s stamina with Frostbite’s frost charges. Identify which values come from the shared definition and which belong to each character or item. Check that stamina regeneration has one source of truth across Stats, Resource pools and Playtest.
- [ ] Discuss whether Frostbite’s durability and effectiveness should use the shared resource system. Keep the [agreed item behaviour](#item-durability) as the comparison criteria.
- [ ] Decide whether a resource can temporarily exceed its maximum. Compare giving Erik stamina above his current limit with temporarily raising that limit.

### Shared random selection

- [ ] Follow the [weight ownership rules](selection_and_targeting.md#shared-random-selection). Use groups and selections for candidates and eligibility. Keep weights, count and duplicate policy on each requesting rule. Use one draw implementation for previews and gameplay.
- [ ] Share the Game Lab controls for **Equal chance** (default), **Calculated weight** from a property, stat or formula, and **Individual weight**. Test a new match, a manual exception to a calculation and resetting the exception.
- [ ] Show actual first-draw chances without requiring weights to total 100. Offer **Generate example** and **Reset weights**. Check zero weights, no eligible choices, too few candidates, draws with and without replacement and reproducibility with the same seed and inputs.
- [ ] Use the same great axe techniques for Erik's proficiency and berserker generation. Change Whirlwind's weight in one rule and verify the other rule is unchanged. Check that changing AI preferences leaves both distributions unchanged.
- [ ] Migrate existing skill pools before retiring their Library entry. Preserve members, references and effective weights, including inherited values and the current AI fallback. Preserve guaranteed skills, equipped skill exclusions and priority across overlapping pools. Check save, reload and isolated publication.

## Proposed implementation priorities

See the [project dependency review](../../GAME_SYSTEM_DEPENDENCIES.md#recommended-sequence) for the suggested order across systems, separate co-op task dependencies and checks for reuse. The numbered steps and audit below remain the agreed sequence.

The architecture audit puts the data model first. Keep the existing beta usable while changing it. Preserve IDs, links, overrides, old backups, published snapshots and the separation between saving and publishing. Run focused tests at each step. Use Frostbite as a working example across the editor, Inspect and Playtest. Keep the original combat lab available for comparison.

### Before creating game content

**Finish traits before the team starts using Game Lab to author game content.** Keep the beta available for editor development, test definitions and isolated playtests. Review modifier responsibilities first, then conditions. Use [the agreed clean start](modifier_editor_scope.md#clean-start-inventory) for the three starter modifiers. Keep the condition engine for traits, effects and other supported uses.

- [ ] Complete [Step 15](#configurable-trait-parameters-and-inheritance). Create, assign, inherit and remove a reusable trait. Verify that inherited traits remain read-only and can be disabled and re-enabled independently of local additions.
- [ ] Verify [conditional bonuses](#verify-conditional-bonuses) with Frostbite and Erik, including an unconditional trait, a conditional passive bonus, a triggered action and a temporary status. Check that removing the last source of a property leaves its modifiers inactive.
- [ ] Verify conditional traits through save, reopen and isolated publication when supported. Confirm the same grant applies once and other weapons keep their settings.

### Phase 1 — Data foundation

- [x] 1. Separate supported resource kinds, navigation and editor configuration. Moving a menu entry must leave validation and saved definitions intact.
- [x] 2. Add [versioned migrations](#persistent-storage-and-publishing) for individual definitions. Load mixed versions, preserve reference identity, reject unsupported future data safely and check that loading twice changes nothing.
- [x] 3. Generalise property definitions and groups for predefined categories. Share defaults, bounds, units, link targets and validation between editors. Keep the existing layout and behaviour.
- [x] 4. Implement [individual publishing, Stage 1](#individual-publishing). Load only published resources in the game and protect the last good versions.
- [x] 5. Extend [inheritance](#inheritance-duplicate-sources-and-stacking) to individual list entries. Add, disable and restore one grant while keeping future updates from the type and material.
- [x] 6. Support [local and reusable entries](#local-and-reusable-resources) with stable identities. Promote Ignite to a shared effect and check that it still rolls once.
- [x] 7. Add Stage 2 of [individual publishing](#individual-publishing) with separate draft validation, [confirmation](#confirmation-and-review-history), batch dependency checks and inherited impact reports. Preserve incomplete drafts and review only affected values when a source changes.

RPG-147 completed steps 1–3 with all 343 original definitions. The [RPG-148 playtest baseline](README.md#playtest-baseline-rpg-148) retained 112 definitions and moved armour examples into tests. RPG-171 removes the three reviewed starter modifiers, leaving 109. RPG-262 keeps 104 shared definitions and moves the additional example axes to tests. Use version 7 backups for imports. Earlier drafts can be converted in the RPG-147 checkout.

### Phase 2 — Calculations

- [x] 8. Connect [properties and stats](#properties-stats-and-modifier-targeting) to their owners. Distinguish item damage from an actor's damage bonus.
- [x] 9. Give modifiers explicit targets. Verify an adjustment to Frostbite's Heavy Attack leaves other attacks alone.
- [x] 10. Extend [conditions and tag checks](#tags-and-property-checks-in-conditions) to properties, sources and targets.
- [x] 11. Unify [permanent and temporary calculations](README.md#stat-calculations-rpg-158). Check two ordinary +20% bonuses on 100 give 140 regardless of source.
- [x] 12A. Build the [formula engine](README.md#formula-engine-rpg-162). Try templates, local and shared uses, explanations, graph comparison and isolated publication.
- [x] 12A.1. Build [shared selections](README.md#shared-selections-rpg-163) for definitions and modifiers. Check local and reusable rules, inheritance, ranked previews, exclusions, explanations and isolated publication. Track live targeting separately in the [twelve decisions](selection_and_targeting.md#twelve-decisions).
- [x] 12B. Configure [stacking groups](#configure-groups-in-game-lab) to match, select, combine and limit effective contributions on one target. Test with example values before independent statuses arrive in Step 14.
- [x] 12B.1. Review wording across all five tabs. See the [audit results](wording_audit.md) and [independent walkthrough still to do](wording_audit.md#independent-walkthrough).
- [ ] 12B.2. Let designers [save stacking group matching rules as a reusable selection](#save-matching-rules-as-a-reusable-selection) before starting 12C.
- [ ] 12C. Make reusable calculation profiles for groups. Connect them to the shared formula engine and explain the result for each contribution.

### Phase 1 and 2 audit

Complete this audit after Step 12 and before starting Phase 3. Keep the existing step numbers.

- [ ] Review [resource lifecycles](README.md#resource-lifecycle) across definitions, editors, previews and Playtest. Trace who creates, owns and releases models, equipment, audio and controls. Check startup, repeated visits, cancellation, replacement, unopened views and shutdown. Extend the [cleanup test](../../tests/game_lab_cleanup.gd) for uncovered paths and record any unexpected diagnostics.
- [ ] Review scene inheritance and script replacement. Compare the [inherited Playtest player](../combat_lab_beta/gameplay_body.tscn) with the [sparring bot’s explicit script change](../combat_lab_beta/knight_match.gd). Identify why each override exists, what gets initialised twice and where behaviour diverges from gameplay. Compare inheritance with composing a shared character with player, AI or Game Lab controllers. Record which approach fits each case and why before changing the architecture.
- [ ] Walk through the same Frostbite attack with Erik in Playtest and the game where supported. Hold equipment, inputs and timing constant. Compare movement, combat and stat results. Document intentional simulation differences, unavailable inputs and any duplicated gameplay logic.
- [ ] Review [automatic grouping by property](#automatic-grouping-by-property) against the shared stat and stacking calculations. Check separate rules for increases and decreases and identify remaining work for permanent modifiers and attack-specific bonuses.
- [ ] Recheck the [selection and targeting dependencies](selection_and_targeting.md#checks-for-later-consumers). Verify that two grants using one definition stay distinct, a repeated match counts once and later runtime features have an owner.
- [ ] Verify [Step 12B.2](#save-matching-rules-as-a-reusable-selection) in [stacking groups](README.md#stacking-groups-rpg-166). Let designers configure matching rules locally first. Suggest a name from the group, copy the supported filters into a [reusable selection](README.md#shared-selections-rpg-163) and explain which checks stay with the group. Offer to link the group or keep its local rules. Cancelling leaves the draft unchanged.
- [ ] Compare **Cold Slows** before and after linking. Check both eligible effects and the group that actually wins when rules overlap. A selection currently outranks a tag alone, even when both match the same effects. Flag any differences before linking. Verify manual assignments, exclusions, reset, reload and isolated publication. Reuse the selection for Winterborn and confirm that moving Frostbound to another stacking group alone leaves its eligibility for Winterborn unchanged.
- [ ] Review shared collection references after testing selection reuse. Identify which consumers actually need direct membership and which collections to support first. Let each system supply its own members and let selections filter them. Distinguish all members, active effects on one target and values counted in the calculation. Check affected definitions before changes and prevent direct and indirect circular references. Keep live queries with the systems that provide the required state.
- [ ] Check the ownership of [validation messages and stored keys](wording_audit.md#remaining-work) before changing any wording that doubles as an identifier.
- [ ] Revisit the original goals and decisions added during Steps 1–12. For each commitment, record what is complete, partial, missing or deliberately deferred. Keep optional [Game Lab ideas](IDEAS.md) separate from agreed work.
- [ ] Verify the results against the code, tests and a Frostbite and Erik walkthrough. Check the data model, editor controls, inheritance and resets, reusable entries, review and publishing, calculations and the behaviour available in Playtest and the game. Record gaps even when the parent step is checked off.
- [ ] Audit [gameplay modifier support](README.md#which-stats-accept-modifiers) across numerical properties. Record which properties already support targeting, which should be exposed and which are technical safeguards. Check ownership, inheritance, conditions, formulas, inspection and circular dependencies. Preserve explicit choices when introducing **Automatic**, **Allowed** and **Locked**. Verify reset to Automatic and ensure safety limits always apply.
- [ ] Test Erik's Deep Freeze trait granting +2 Max Stacks to a Frost Nova effect with a base of three. Check five when allowed, three when locked and five after unlocking. Keep the base at three, other skills unaffected and unrelated bonuses active. Repeat with equipment and temporary effects. Check the preview and an isolated published copy. Reuse this test for [status limits in Step 14](#status-stacking-and-reapplication).
- [ ] Resolve the current publication conflict for locked stats. Keep otherwise valid modifiers attached, explain inactivity in inspection and allow publication when the lock is the only issue. Check that ignored attempts cause no value change or reaction. Keep validation for invalid links, incompatible targets and malformed calculations.
- [ ] Update the roadmap for Phases 3–9. Give each outstanding commitment a phase, dependencies and a testable completion check. Flag any gaps that need attention before Phase 3 and record open decisions in the [handover](../../SESSION_HANDOVER.md).

### Phase 3 — Gameplay resources

- [ ] 13. Extend [triggers and effects](#effects-conditions-and-statuses). Include [status and stack events](#step-13-status-and-stack-events). Catch incompatible event assignments such as an On hit effect intended for On parry.
- [ ] 14. Implement independent [statuses](#status-editor-and-control-restrictions), including [stacking and reapplication](#status-stacking-and-reapplication), removal, control limits and interactions.
- [ ] 15. Finish traits, including activation conditions, [trait parameters](#configurable-trait-parameters-and-inheritance) and local adjustments. Complete the [checks before creating game content](#before-creating-game-content).
- [ ] 16. Implement passive skills and [migrate perks](#future-migration-from-perks). Preserve Riposte's ID and single stamina reward when renamed Parry Recovery.
- [ ] 17. Extend active skills, application rules and proficiency. Follow the [shared random selection checks](#shared-random-selection) for skill rewards. Try Frozen Cleave alongside existing Frost Nova.
- [ ] 18. Generalise materials and equipment calculations. Test a Mithril weapon and [armour protection](#armour-protection-and-structural-damage).

### Phase 4 — Interface and creation

- [ ] Follow up on [RPG-167 interface findings](wording_audit.md#remaining-work). Include discoverable help for keyboard users, linked definition details and comparisons that preserve current work. Test long names and narrow screens.

- [ ] **Compare shared workflows across Game Lab.** Start with modifiers, conditions, formulas and stacking groups. Try linking a reusable formula or selection, changing one local modifier, finding and resetting the change, previewing the result and cancelling or applying the edit. Reuse the same interface for equivalent steps. Keep specialised tools such as formula graphs where they help. Repeat the [interface review](#final-team-review) when the remaining screens are in place.

- [ ] 19. Reorganise [Game Data navigation, filtering and overview](#game-data-categories-layout-and-filters). Find an axe, inspect its weight source and return from editing without losing the selection.
- [ ] 20. Build the universal property editor around [required, suggested, conditional and optional properties](#mandatory-and-optional-properties).
- [ ] 21. Add the confirmation and review interface. Try Great Axe changing from 6 to 8 kg and preview the [impact of publishing a type change](#impact-report-for-inherited-changes).
- [ ] 22. Unify creation flows starting with weapons and armour. Create a missing type or material inline and return to the item.
- [ ] 23. Add the [model library and attachment points](#3d-model-library-and-attachment-points). Replace a placeholder and check individual grip overrides.

### After the foundations

Focus on Character, [Animation and combo tools](#animation-tab-and-navigation-from-game-data), [AI & Behaviour](#ai--behaviour-editor-and-reusable-profiles) and [Playtest](#playtest-simulation-and-debugging) in turn. Keep testing supported mechanics as they arrive. Verify published gameplay independently of the [lab simulation](README.md#scope-of-the-simulation) and check networked changes with two clients before promoting the beta.

Use separate trials for damage and armour, block before armour, impact, interruptions, cooperative openings and status interactions. Keep movement, environmental interactions and economy as follow-up projects. Editable resource categories remain in [Game Lab ideas](IDEAS.md#custom-resource-categories).

## Playtest simulation and debugging

Reserve these tools for Playtest after the foundations. Use the same condition evaluator as the [Game Data preview](#condition-preview-in-game-data). With the same inputs and evaluation timing, both views should show the same result and sources.

- [ ] **Interactive simulation** — Run, pause and step through Erik’s Heavy Attack with Frostbite against a selected target. Change equipment between attacks and inspect the next hit.
- [ ] **Temporary overrides** — Change stats and properties for the current trial. Mark each override and allow individual resets or a full reset. Verify that ending the trial leaves drafts and published definitions unchanged.
- [ ] **Apply and remove statuses** — Once statuses are supported, freeze one target, inspect Shatter on impact, then remove Frozen and repeat. Leave other targets unchanged.
- [ ] **Compare scenarios** — Repeat an attack with Erik at 24% and 25% stamina at impact. Compare the result of a ≥25% check and the resulting damage side by side.
- [ ] **Combat debugging** — Inspect one hit per target. Show the attack source, values at the time of each check, reasons for failed or unavailable checks and how each modifier affected the damage.
- [ ] **Event history and replay** — Replay a recorded attack from start through impact. Verify that a stamina cost of 24 takes Erik from 48/100 to 24/100 and that the history explains why the ≥25% check passed at the start but would fail at impact.
- [ ] **Open in Playtest** — Carry the selected actor, weapon, skill, target and condition from the Game Data preview into Playtest. Return to the same editor selection without losing unsaved work.

## Armour protection and structural damage

These are proposed changes to the [armour editor](README.md#create-armour-armour-types-and-materials). All numbers below are starting values for playtesting.

- [ ] Give each armour type base protection. Try Plate at 100 and Chainmail at 60. Keep the existing slashing, piercing and blunt percentages on the type.
- [ ] Give materials a protection multiplier. Use 100% when no material is selected. Keep weight in kilograms on each piece.
- [ ] For comparison with whole-set protection only, test how much each slot contributes. Try Chest 100%, Legs 70%, Head 50%, Hands 20% and Feet 20%. For a direct hit, use the protection of the piece covering that location with no coverage discount.
- [ ] Show each step and its source in the property editor. Calculate protection at the hit location as type base × material percentage. Apply the damage-specific percentage once to that result.
- [ ] Let an individual piece override protection. Check that changing the shared material updates only values that still inherit it. **Restore base** should recalculate the current inherited value.
- [ ] Compare the same construction in different materials, then compare a chest piece with gloves. Check that changing material keeps the piece's weight unchanged.

### Example values to test

| Material | Protection multiplier | Plate chest protection | Chainmail chest protection |
|---|---:|---:|---:|
| Iron | 100% | 100 | 60 |
| Steel | 120% | 120 | 72 |
| Mithril | 150% | 150 | 90 |
| Adamantine | 180% | 180 | 108 |

With these values, a Mithril plate breastplate gives 150 protection. At 150% slashing protection it gives 225 points against slashing. A Mithril chainmail chest piece gives 90 base protection.

### Character structural damage and item durability

- [ ] Keep structural damage on the character separate from [item durability](#item-durability). Load a legacy save with a shield at zero durability and verify that the player still owns the shield but cannot use it to block. Preserve ownership, enchantments and unrelated progress.
- [ ] Track structural damage on the character. Health tracks injury and stamina pays for exertion. Repeated impacts can destabilise the defender, increasing susceptibility to interruptions, stagger, pushback, knockdown and cooperative openings. Changing equipment should leave the character's accumulated structural damage intact.
- [ ] Keep armour protection constant as structural damage rises. Test how much armour reduces incoming structural damage separately. Try Cloth 0%, Padded 15%, Leather 10%, Chainmail 15% and Plate 30%. A hit worth 40 structural damage would add 28 through plate. Count each source once.
- [ ] Compare the same chest hit at 0%, 50% and 100% structural damage. Against 150 slashing protection, a 100-point slash should deal 40 health damage in all three trials. Disable critical hits and temporary modifiers for the comparison. Log interruption resistance and opening chances alongside the unchanged protection.
- [ ] Apply Armour Fractured, Sunder or Corrosion separately. Show the explicit temporary reduction, its source and expiry. Verify full protection returns even if structural damage stays high. If a future skill dislodges a helmet, only the uncovered head loses its protection.
- [ ] Repeat shield blocks with full stamina, then while exhausted. Replace the one-point loss per blocked hit with the existing guard, stamina and structural damage rules. Test that a guard break opens the defender briefly and that the same shield works again when the defender recovers. Try an ally using Stabilize and verify that the character regains stability without changing equipment.

## Item valuation and merchant prices

Proposed for Game Lab. All prices and multipliers below are examples for playtesting.

- [ ] Give combat effectiveness and rarity independent controls. Try a rare ceremonial golden sword that sells for more than a common iron sword even though the iron sword performs better in combat. Changing rarity should leave combat stats alone.
- [ ] Calculate an item's gold value once, then use it to calculate what each merchant will pay or charge. Visiting a different shop should leave the item's underlying value unchanged.
- [ ] Price each benefit once. If Mithril's multiplier already covers its extra protection, skip any extra charge for that inherited benefit. Apply a separate rarity premium only for scarcity the material price does not already cover.

### Economy settings in the property editor

- [ ] Add an **Economy** group to the relevant Game Data editors. Show where each value comes from and which items inherit a change.

| Where to edit | Setting | Example |
|---|---|---|
| Weapon types and armour types | Base gold value for the ordinary item | Plate costs 100 gold |
| Materials | Value multiplier | Iron ×1, Mithril ×3 |
| Equipment slots | Price multiplier independent of protection coverage | Chest ×1, gloves ×0.25 |
| Craftsmanship | Quality multiplier | Standard ×1, masterwork ×1.5 |
| Rarity | Separate scarcity multiplier | Ordinary ×1, rare ×2 |
| Enchantments, traits, skills and effects | Optional gold added when an item grants the benefit | Fire resistance +50, water breathing +100 |
| Individual items | Calculated value, optional fixed value, **Can be sold** and **Can be traded** | Give a unique relic a fixed value of 2,000 gold |

- [ ] Show the full calculation on the item. Explain that ×1 leaves a value unchanged, ×1.5 raises it by half and +50 adds 50 gold. Let **Restore base** remove a local override and show the recalculated value. For a fixed value, show which steps it replaces and keep merchant prices separate.

### Adjust calculations in Game Lab

- [ ] Under **Game Data → Calculations → Item valuation**, let designers pick a sample item and adjust shared pricing rules with labelled numbers, sliders and switches. Show the default, current value and a reset button for each setting. Preview before and after prices side by side. **Save** applies the changes to the draft and **Cancel** discards the edits.
- [ ] Start with this order. Multiply the type's base value by material, slot, craftsmanship and rarity. Add the gold from extra benefits. Use ×1 for any unused multiplier and zero for missing bonuses. Round once at the end.
- [ ] Let designers adjust how strongly craftsmanship and rarity affect price and edit slot factors. Keep each material's own multiplier in **Materials → Economy**. Show a link to that setting from the calculation breakdown.
- [ ] Check that repeated combat and changes to the owner’s structural damage leave the base resale value of the same item unchanged.

### Worked example for a Mithril breastplate

| Step | Calculation | Running value |
|---|---|---:|
| Plate | Base value | 100 gold |
| Mithril | 100 × 3 | 300 gold |
| Chest | 300 × 1 | 300 gold |
| Masterwork | 300 × 1.5 | 450 gold |
| No extra rarity premium | 450 × 1 | 450 gold |
| Fire resistance enchantment | 450 + 50 | **500 gold** |

- [ ] Change Mithril from ×3 to ×2 in the preview. With all other settings unchanged, the breastplate should fall from 500 to 350 gold. Check that an iron piece and a relic with a fixed value stay unchanged.
- [ ] Restore Mithril to ×3. Check that the enchantment adds 50 gold once, bringing the total back to 500 gold.

### Merchant offers

- [ ] Add a merchant preview beside the item value. Show **You receive** when selling and **You pay** when buying. Adjust the merchant's buying and selling rates separately, then test bargaining skill, reputation, local supply and demand, merchant specialisation and whether the goods are stolen. Show each adjustment in gold.
- [ ] Try selling the same 500-gold breastplate to a blacksmith who pays 75% and an innkeeper who pays 50%. The player should receive 375 or 250 gold respectively. If the blacksmith charges 125% to sell it back, the player pays 625 gold.
- [ ] Check that the **Can be sold** and **Can be traded** settings work independently and that changing merchants never changes the item's stats or rarity.

## Persistent storage and publishing

See the [beta storage guide](README.md#definition-ids-and-project-storage) for the current workflow. A designer should be able to save one definition, close the lab and come back to it without publishing unfinished work.

### Save, reopen and publish

- [x] Give the Game Data library a common way to load, save, find and delete definitions. Keep those operations independent of the file format or database so the editors can use the same controls if storage changes.
- [x] Store one text resource per definition in `game_data/definitions/<category>/<uuid>.tres`. Discover files on open or reload without a shared index.
- [x] Verify two branches can add weapons and same-name skills independently, merge through Git and retain the correct skill links without publishing.
- [x] Keep earlier local slots available through Backups. Show additions and differences before importing them into the project.
- [x] Make **Save** persist the current definition immediately. Require no second **Save draft** step. **Cancel** discards only unsaved edits. If a write fails, preserve the previous file and keep the editor open with the work recoverable.
- [x] Try creating Mithril from the breastplate form. Save the material, cancel the breastplate and restart Game Lab. Mithril should still be available. The unfinished breastplate should be absent.

### Individual publishing

**Stage 1 is implemented in RPG-149.** See [Publish one definition](README.md#publish-one-definition) for the controls and [publication tests](../../tests/game_lab_publishing.gd) for migration, failures, dependency isolation and runtime loading. Stage 2 uses per-entry inheritance and the review model.

- [x] Open the selected saved entry in the publication panel. Search, filter by publication status or NPC settings, compare the two copies and publish one definition at a time. Show **Publish changes** after an edit.
- [x] Offer **Restore published** with a preview and confirmation. Test restoring Raider health from 420 to 245 and cancelling without changing either copy. Verify restoring an axe keeps other skill edits.
- [x] Validate the proposed published set. Review missing prerequisites individually. Keep published versions of modified direct and indirect dependencies and warn about the difference. Reject stale files, unresolved links, duplicate IDs and circular inheritance. Test an unwritable destination and verify the last published set still loads.
- [x] Check the game loads without the editor's starter records. Test no definitions, a single Raider override, an axe with its prerequisites and a binding change that preserves unrelated weapon edits.

- [x] Keep the working copy in `game_data/definitions/<category>/<uuid>.tres` and the last published copy in `game_data/published/<category>/<uuid>.tres`. Track both in Git under the same permanent definition ID. The first publication creates the second file. Later saves change only the working copy.
- [x] Migrate the previous snapshot using its published values and links. Verify a newer working edit stays private to the lab. Game Lab and Playtest can use working copies. The game loads only published definitions and their published dependencies on the next launch. Keep temporary Playtest settings out of both copies.
- [x] Show Draft, Published, Modified and Invalid in the review list, on the selected entry and in the publishing filter. A dependency issue found during review can block publication even when a previous version is playable.

**Stage 2 · RPG-152**

The [review and publication guide](README.md#publish-one-definition) covers the current data model and controls. [Service tests](../../tests/game_lab_review.gd) and [panel tests](../../tests/game_lab_review_ui.gd) use isolated copies. Future field types, editor refinements and illustrative balance trials below stay open until tested.

- [x] Start the existing 112 definitions awaiting review. Offer one initial bulk selection with field and group controls. Preserve approval across reloads without creating overrides.
- [x] Keep structurally sound incomplete project drafts editable. Require review of active values, including suggested defaults, before publishing. Preserve intentional zeroes and ignore inactive weapon groups.
- [x] Update references that still match in working copies during unpublishing. Protect unrelated edits and show which drafts already have a different choice.

- [x] Add **Publish selected** for a reviewed group. Keep [Save, Confirm item and Publish](#save-confirm-and-publish) separate. Show exactly which saved revisions will go into the game.
- [x] Show publication status separately from review status in the main **Filters** dropdown. A confirmed item can still be an unpublished draft.

| Publication status | What the designer sees |
| --- | --- |
| Draft | The definition has no published copy. |
| Published | Its saved content matches the published copy. |
| Modified | The working copy contains unpublished changes. **Compare with published** shows the differences. |
| Invalid | A problem blocks publication. Show the reason, the field to fix and whether an earlier version is still in use. |

#### Edit an already published weapon

- [ ] In a separate balance test, publish Frostbite, then edit and save the working version below. Reopen Game Lab and check that Frostbite shows **Modified**. Compare both versions side by side.

| Frostbite property | Published game | Working version in Playtest |
| --- | ---: | ---: |
| Base damage | 100 | 120 |
| Weight | 8 kg | 9 kg |
| Freezing chance | 15% | 25% |

- [ ] Commit and merge the working file alone. Robert and Linus should see the new numbers in Game Lab after pulling and reloading. Their game should still use the published values. Choose **Publish changes**, review the differences and verify the new values on the next launch. Share the published file through Git as a separate step.
- [ ] To roll back a published balance change, use Git to restore an earlier revision into the working copy, review it and publish again. Try this with a Mithril protection multiplier. Keep the UUID throughout. Defer [in-app publication history](IDEAS.md#publication-history).
- [x] Offer **Unpublish** with an impact overview. List every published reference to Frostbite. Let the designer choose a compatible replacement or remove an optional reference directly in the overview. Block confirmation while any required reference is unresolved. Defer [automatic replacement suggestions](IDEAS.md#automatic-replacement-suggestions).
- [x] Preview the exact reference changes and removal together. On confirmation, validate and apply the entire set together. Cancelling or failing must leave the published set unchanged. Keep Frostbite’s dependencies published. Draft-only references can stay in place.
- [ ] Reopen Frostbite in Game Lab and Playtest. Verify its publication status is **Draft** and its ID, edits, inheritance and existing review status are preserved. Republish unchanged without repeating valid confirmations.

#### Check dependencies before publishing

- [x] Extend the single-entry checks to a whole selection, including conditional requirements and version conflicts. Link each problem to its source. If validation or writing fails, leave the entire previous published set playable.
- [ ] Try publishing Frostbite with Great Axe, Mithril, Heavy Attack and its animation already published. Its **Freezing** trait applies the **Frozen** status. Both are drafts. Show “Frostbite requires two unpublished definitions” and list both, including the path **Frostbite → Freezing → Frozen**. Offer **Review dependencies**, **Publish all required** and **Cancel**. Verify that approval publishes all three together and cancellation changes nothing.
- [ ] Now give Heavy Attack an experimental edit shared by 20 weapons. Use its last published version by default. Show any resulting difference from Playtest. Require explicit selection and a separate impact review to include the edit. If Frostbite needs the newer version, explain why and block publication until the designer resolves the dependency.

#### Impact report for inherited changes

- [x] Before publishing a shared definition, compare effective values in the existing and proposed published sets. Include indirect users, respect local overrides and exclude unrelated working edits. Let designers expand each group, inspect the source and old and new values, then proceed or cancel.
- [ ] Change Great Axe base damage from 100 to 120. Show **12 published weapons reference Great Axe · 9 inherit 100 → 120 · 3 keep their overrides**. Check that the three unchanged weapons keep their review status. Cancel and verify all game values stay unchanged.
- [ ] Publish the type alone. On the next launch the nine inheriting weapons should receive 120 without republishing each weapon. Preserve their links and any unrelated draft edits. In Game Lab, flag only changed inherited values for [review](#review-changed-values-and-their-history). Verify the game works without the editor or a database connection.

### Search and impact preview

- [ ] Before saving a shared change, list direct and indirect users by category. For Mithril, follow links to breastplates, helmets, gloves, great axes, swords, recipes, loot tables, merchants and NPC loadouts. Distinguish references from values that actually change because some pieces override the shared setting.
- [ ] Try a sample preview such as “This change affects 37 items, 12 crafting recipes and 8 NPCs.” Let designers open each list and inspect the old and new values.
- [ ] Test searches for two-handed weapons with more than 100 damage, Mithril armour, enemies that can inflict bleeding, skills missing animations, items with manual gold values and unused materials.

### Storage options and collaboration

- [ ] Compare approaches using the same sample library. Start with text files for offline work, readable Git changes and per-file history. Evaluate local SQLite if indexed searches or relationship queries become slow. Compare loading time, search speed, migration effort and merging concurrent edits. SQLite still works offline, but sharing one database file through Git makes changes harder to review.
- [ ] Consider a shared database if the team needs live collaboration. Try Paul creating Mithril, Robert equipping an NPC with Mithril armour and Linus designing a Mithril weapon. Confirm both editors see the saved material with the same ID before anyone publishes it to the game.
- [ ] Test two designers editing the same material. Warn before overwriting a newer revision, let them compare changes and handle lost connections without losing drafts. Track creator, last editor, timestamps, revision history and review status. Restore an earlier revision without changing its ID.

## Permanent definition IDs and instance IDs

A **definition ID** identifies the shared design in Game Lab. An **instance ID** identifies one particular item or character in a saved world. Many instances can refer to one definition.

### Identity in Game Lab

- [x] Assign permanent UUIDs to all current Game Lab definitions. New definitions and duplicates receive fresh IDs.
- [ ] Extend the same approach as more systems arrive. Cover weapons, armour, accessories, types, materials, skills, actions, animations, effects, modifiers, traits, stats, calculations, classes, races, proficiency profiles, NPC and character templates, quests, dialogue, loot tables and crafting recipes.
- [x] Separate the three fields below. Designers should be able to select a definition by name without typing or memorising a UUID.

| Field | Iron Great Axe example | Editing rule |
|---|---|---|
| Definition ID | `550e8400-e29b-41d4-a716-446655440000` | Generated once, read-only and used for references |
| Internal name | `iron_great_axe` | Readable developer label. Check for conflicts and warn about scripts or tools using the old name before renaming. |
| Display name | Iron Great Axe | Editable player-facing name that can be translated |

- [x] Show the UUID and **Copy ID** under **Identity → Technical information** for equipment. Show internal names, dates, links and reference counts under **References** for every definition.
- [x] Keep the ID when editing, renaming, saving, reloading, publishing or restoring a revision. Give duplicates and new variants fresh IDs while keeping their intended links. Never assign a deleted definition's ID to a new record. Block deletion while references remain or offer an explicit replacement.
- [ ] Link a Mithril Breastplate to the Plate type, Mithril material, Magic Resistance trait and Reflect Damage effect by definition ID. Rename Mithril to Moonsteel. Verify that armour, weapons, crafting recipes and merchants still reference the same material and that the other three links remain intact.

### Migrate and verify existing content

- [x] Back up older drafts and build an old-key-to-UUID map once for shared definitions. Migrate references together, including parents, equipment, movesets, animation assignments, proficiency scores and skill pools. Preserve existing readable keys such as `iron_great_axe` as internal names. Check built-in IDs used directly by scripts.
- [ ] Reuse the same mapping across the team's drafts for confirmed shared definitions. Flag ambiguous matches for review. Two people may have independently created different records called `heavy_attack`. Verify they remain distinct after combining their work.
- [x] Compare record counts, links, inherited values and calculated stats before and after migration. Reopen, migrate again and publish a test copy. IDs must stay unchanged. Report unresolved links and keep the original draft recoverable.

### Individual items in inventories and multiplayer

| Saved property | Robert's axe | Paul's axe |
|---|---|---|
| Shared definition ID | Same Iron Great Axe UUID | Same Iron Great Axe UUID |
| Instance ID (shortened for display) | `a31f…` | `b72c…` |
| Sharpness (Sharpenable trait) | 85/100 | 32/100 |
| Enchantment | Fire | Frost |
| Owner | Robert | Paul |

- [ ] When implementing inventories, give each newly created axe its own instance ID and store its definition ID alongside it. Keep owner, current sharpness for weapons with the Sharpenable trait and individual enchantments on the instance. Sharpening Robert's axe should leave Paul's axe and the shared design unchanged.
- [ ] Trade Robert's axe to Paul, drop it, pick it up, save, reload and reconnect both players. Verify that both clients agree on the same two instance IDs and their individual state. Trading transfers ownership while preserving identity. Creating a third axe gives it a new instance ID.

## Attack speed and handling

- [ ] Let the chosen animation and its phase timings in **Animation** set the natural pace of each attack at ×1.0 (100%). Inspect **Attack speed** and phase timings in **Animation** through the weapon shortcut. Omit a separate Handling page. For a faster axe, choose a quicker swing or adjust that action's timings. A magical axe can grant a haste effect while equipped.
- [ ] Give characters an attack speed multiplier starting at ×1.0. Let skills, traits and effects change it. Under **Game Data → Calculations**, try limits of ×0.5 to ×1.25 in Playtest. Treat a complete freeze as its own status. Keep attack, defence, movement and overall action speed distinct from the global Playtest speed control.
- [ ] In Playtest, try a narrower range around ×1.0 for buffs and debuffs, for example ×0.9 to ×1.1. Compare changing the whole attack with changing recovery alone. Check time to contact, time until the next attack and the opportunity to react. Keep limits and affected phases open for discussion.
- [ ] Keep damage, stamina spending, cancellation, parry and combo events aligned with their positions in the affected animation. Apply and remove a slow partway through a swing. Check that events happen once and the opponent's own timing stays independent.
- [ ] Test a 1.80 s Great Axe Heavy Attack at constant speed. Divide the original duration by the multiplier. Chilled (×0.8) takes 2.25 s, normal (×1.0) takes 1.80 s and Berserk (×1.2) takes 1.50 s. Try a frost spell that slows attacks by 15% and movement by 40% independently.
- [ ] Remove **Handling** from weapon types, individual weapons, Playtest and timing calculations. Check existing overrides and flag any non-standard speed or handling values for review before retiring them. In the whole-attack trial, verify that preparation and windup use the same playback rate as the remaining phases in the lab and published game.
- [ ] Give each action separate movement and turning limits per phase. Try allowing 80% movement and 100% turning during preparation, then 10% movement and 5% turning during the strike. Check whether a sidestepping opponent can escape once the axe gains momentum. Avoid adding another automatic timing penalty for weapon weight.
- [ ] Test a proficiency passive such as **Controlled Momentum** that improves turning during windup by 15%, reduces stamina cost by 10% and opens an extra cancellation opportunity. Show which settings the passive changes.

## Weapon length and attack reach

- [ ] Under **Model & Collision**, edit the model, scale, grip points and damaging areas. Show the model's total length and primary grip-to-tip distance as calculated measurements. Keep the axe head and shaft distinguishable when checking contact.
- [ ] In **Animation**, trace the damaging areas during active frames. Measure minimum and maximum reach from the character's starting position and show the sweep from above. Include grip, pose, body rotation and forward movement. Compare a slash and a lunge with the same sword. Use these measurements to help AI choose an attack at a given distance.
- [ ] Keep calculated measurements read-only on the weapon and action. Give **Playtest → Weapon adjustments** temporary controls with original values, current values, a reset for each control and **Reset all**.

| Playtest control | Starting value | What to try |
|---|---:|---|
| Weapon length | 100% | Stretch the preview along the weapon from the grip. Show the change in centimetres and update the matching collision areas. |
| Grip position | 0 cm offset | Move the hand along the handle and compare the distance to the tip. |
| Additional reach | 0 cm | Extend or shorten the test hit area independently. Show any extension beyond the model as a transparent shape. |
| Forward movement | 100% | Change how far the attacker steps during this action. Show the distance travelled in centimetres. |
| Collision width | 100% | Try a wider or narrower hit area against a sidestepping target. |

- [ ] Toggle the original outline, adjusted model, damaging areas, attack trajectory, maximum reach and distance to the opponent. Let designers compare the same attack from the same starting position against a stationary dummy and a moving opponent. Keep weight, playback speed and timing fixed while testing reach, then vary them separately.
- [ ] Save an optional **test preset** with the weapon and action, original measurements, adjustments, measured result and designer notes. Reload it for comparison. Confirm that resetting or leaving Playtest restores normal behaviour and that saving a preset or publishing leaves the original definitions, models, animations and collision shapes unchanged.

### Iron Great Axe reach experiment

- [ ] Start with a Heavy Attack that falls short. Try lengthening the weapon by 15 cm, then reset and try a 15 cm longer step. Compare both with a 5 cm longer handle and a 10 cm longer step. Reset the extra hit area to zero for these trials so every hit has a visible explanation.
- [ ] Record the measured reach for each attempt. A sample preset might show 2.10 m originally and 2.25 m after the combined change. Measure the result because the angle of the swing affects how much extra length reaches the target.
- [ ] Use the preferred measurements to guide the model or animation revision in Blender. Reimport the asset, disable all temporary adjustments and compare the revised attack with the saved trial. Check contact against both targets and verify that the visible blade reaches the point of impact.

## Impact, interruptions and reactions

These are proposed Playtest rules. The numbers below are examples for comparison. Keep the existing combat values available as a baseline while the team tests the calculations.

### Weapon impact properties

- [x] Keep [Weapons → Impact](../../docs/screenshots/game-lab-weapon-impact.png) read-only. Expand Interruption, Stagger, Structural damage, Pushback and Knockdown individually. Show the current base, net change and total for stagger and pushback. Mark the other three outcomes as planned until their systems supply values.
- [x] Explain how skills, contact speed, weight, armour, blocking and character stability affect a hit. Separate current Playtest calculations from the proposed shared impact score. Include worked examples and keep character and target data out of the weapon overview.
- [ ] In **Animation**, inspect contact speed, direction and timing. Use **Playtest** for impact, pushback, stagger, interruption, knockdown and structural damage against a target. Show each adjustment and its source.
- [ ] Keep **+ Add impact trait** available through **Weapons → Traits**. Filter the existing picker and confirm the new link belongs to this weapon alone. Follow the source to edit the trait.

### Measure one impact per hit

- [ ] Start with **impact = weapon mass in kg × speed at the contact point in m/s**. Use this as a simple score for comparing hits. Leave the effect on health damage and the differences between cutting, piercing and blunt damage open for separate tests.
- [ ] Sample the blade, shaft and grip in world space each physics step. Follow the same point on the moving weapon across samples. Divide its displacement by elapsed game time to get velocity. At a hit, estimate velocity where contact occurred and display both speed and direction. Include the step, body rotation, arm motion, grip and weapon length once.
- [ ] Keep the action's active damage window in charge of when a hit counts. Track one contact per intended hit even if several measurement points touch. Reset samples after a teleport or animation seek. Test smoothing and limits against sudden pose changes without losing genuine peaks.
- [ ] Compare a 0.5 kg dagger at 12 m/s (6), a 1.5 kg sword at 10 m/s (15), a 3 kg great sword at 12 m/s (36), a 4 kg warhammer at 10 m/s (40) and a 5 kg great axe at 14 m/s (70). Check that a slower swing with the same weapon changes the score.

| Great Axe Heavy Attack trial, 5 kg | Speed | Impact score |
|---|---:|---:|
| Early acceleration | 6 m/s | 30 |
| Blade at peak strike | 16 m/s | 80 |
| Blade late in the strike | 12 m/s | 60 |
| Upper shaft at the peak of the same swing | 11 m/s | 55 |
| Lower shaft at the peak of the same swing | 5 m/s | 25 |
| Follow-through | 5 m/s | 25 |

- [ ] Compare the blade and shaft at different distances. Show potential impact outside the active window without awarding a hit. Try a 50% slow (8 m/s, 40) and 10% haste (17.6 m/s, 88) on a stationary swing peaking at 16 m/s. Let designers test how strongly these effects influence impact. Changing global Playtest slow motion alone should leave the score at 80.
- [ ] In **Animation → Impact Analysis**, graph speed over the animation with phase boundaries and active windows. Scrub or step through contact. Show current and peak speed, hit location, direction, mass, impact and predicted reaction against the selected target.

### Traits, modifiers and rules

- [ ] Derive interruption, stagger, structural damage, pushback and knockdown from the shared impact score. Show each outcome's adjustments and relevant target resistance separately. Use **Add modifier** for individual exceptions. A 0% adjustment leaves the calculated value intact. Label temporary calculations and show the source of each change.
- [ ] In **Game Data → Traits**, combine numeric modifiers, rules and triggered effects. For example, give a skill +50% interrupt strength, prevent knockdown and restore 10 stamina only when it actually interrupts an action. Support **Default** (inherit), **Allow** (eligible after resistance checks) and **Prevent** (exclude the outcome).
- [ ] Try traits on a weapon type, unique weapon, skill, material, class, passive and temporary effect. Compare an Iron Warhammer with Crushing and Concussive against Earthbreaker, which inherits both and adds Repelling, Brutal and an earthquake effect. Show a breakdown such as 40 base structural damage × 1.25 from Crushing = 50.

| Example trait | Adjustment to test |
|---|---|
| Disruptive | +50% interrupt strength |
| Concussive | +50% stagger strength |
| Crushing | +50% structural damage |
| Repelling | +50% pushback |
| Unrelenting | Ignore 20% of interrupt resistance |
| Destabilizing | +50% knockdown strength |

- [ ] Compare skills on the same warhammer. Use Light Attack and Heavy Attack as baselines, Armour Breaker for structural damage, Concussive Blow for stagger and Shove for displacement with reduced health damage.
- [ ] Give **Pommel Strike** the **Disrupting Strike** trait. At impact 30, +100% interrupt strength gives 60 and −50% structural damage gives 15 before target defences. Prevent pushback and knockdown. On a successful interruption, play exactly one light stagger. Its brief recovery replaces the earlier idea of instant control. Even a very strong hit with this skill cannot cause a longer stagger.

### When does an action stop?

- [ ] Treat interruption as the decision to stop the current action. Stagger is the reaction that follows. Keep this separate from the player's voluntary cancellation windows. A flinch can play over an attack that continues.
- [ ] In **Animation → Interruptions**, show the target's resistance by phase, including character, armour, stance, traits, effects and structural damage. In the baseline test the hit must exceed resistance. Try just below, equal to and just above the threshold.
- [ ] Strike a knight performing a Great Axe Heavy Attack with interrupt strength 40. Try resistance 10 in preparation, 30 in windup, 80 in acceleration and strike, 50 in follow-through and 15 in recovery. The hit stops preparation, windup and recovery. The knight can take damage while completing the swing.
- [ ] In **Game Data → Calculations**, test resistance 80, 72, 64, 56 and 48 at 0%, 25%, 50%, 75% and 100% structural damage. A warhammer user builds 75% structural damage so an ally's sword strike of strength 60 can stop a swing that previously resisted it. Have an enemy priest restore balance and repeat. Test any chance of interruption at extreme damage separately with repeatable random seeds.
- [ ] Test the full range of reactions for each skill. If the action continues, allow no reaction or a flinch. If it stops, use stagger resistance and the skill's limits to select light stagger or a stronger reaction. Try Light Attack from flinch to medium stagger, Heavy Attack from flinch to heavy stagger, Pommel Strike fixed at light stagger, Shield Bash from light stagger to knockdown and Earthquake from medium stagger to knockdown. Respect immunities and explain the final result.
- [ ] In **Playtest**, choose both characters and actions, adjust impact and resistance temporarily, move contact across a phase boundary and step through the result. Log the impact, traits, current resistance, interruption decision, reaction and time until control returns.
- [ ] Have three goblins attack repeatedly. Compare +50% interrupt resistance for one second after a light stagger with shortening repeated staggers. Test each protection separately. Check whether the player gets a chance to defend and whether a heavy hit can still break through.

### Shared reaction animations

- [ ] In **Animation → Reactions**, start with one shared clip for each reaction below. Begin with a default humanoid set. Let heavily armoured, agile and undead humanoids override individual clips. Allow separate orc and demon sets. Later compare front, back, left and right reactions using the incoming direction.

| Reaction | Example time before full control | Motion |
|---|---:|---|
| Flinch | No lost control | Upper-body twitch while the current action continues |
| Light stagger | 150 ms | Brief recoil, then regain the ready stance |
| Medium stagger | 400 ms | Recoil and take one corrective step |
| Heavy stagger | 800 ms | Stumble several steps and regain balance |
| Knockdown | 1,500 ms or longer including getting up | Fall to the ground |
| Get up | Part of the knockdown trial | Rise into the appropriate stance |

- [ ] Give stagger reactions three editable phases. **Impact** shows the initial recoil. **Imbalance** shows the struggle to stay upright. **Recovery** returns the character to a usable stance. Show phase boundaries, movement limits, cancellation windows and when each control returns on the Animation timeline. Count the reaction's recovery once.
- [ ] Create weight shifts, footwork and recovery poses in Blender. In Godot, interrupt the axe at several points, blend from the current pose into the reaction, preserve plausible weapon momentum and blend back to the equipped stance. Check for snapping and sliding feet. Try upper-body overlays, directional adjustments and modest playback speed changes.
- [ ] Test these control windows with the camera free throughout. Keep attacks locked until recovery ends. Let a rogue roll out of a heavy stagger or a knight recover into guard through an optional skill. Try shortening only Recovery so the initial recoil keeps its timing.

| Reaction | Turning | Movement | Block | Parry | Dodge |
|---|---|---|---|---|---|
| Light stagger | Free | Limited | Immediately | Locked | Late recovery |
| Medium stagger | Limited | Locked | Late recovery | Locked | Late recovery |
| Heavy stagger | Locked | Locked | Locked | Locked | Locked |

## Pushback

**Keep ordinary hits subtle.** A fighter starting a combo at a comfortable distance should be able to land the intended follow-up without chasing a stationary opponent. Reserve large displacements for heavy impacts, deliberate shoves, special abilities and environmental collisions. All distances below are trial values.

### From impact to movement

- [ ] Use the shared impact calculation for weapon hits. Derive displacement from the hit and the target's resistance. Keep the existing fixed weapon distance available for comparison while testing the new calculation. Show the resulting distance against the selected target in the action preview.
- [ ] Start by comparing body mass plus equipment mass, stance and bracing. Then vary movement towards or away from the hit, impact angle, ground grip, structural damage, traits and temporary effects one at a time. Check that the calculation counts equipment mass once. Test whether heavy gear's extra stability offsets its movement cost.
- [ ] Let skills and traits modify push strength or target resistance. Support **Default**, **Allow** and **Prevent** for pushback, a direction setting and an optional maximum distance. Try Repelling at +50% push strength. Show how resistance, limits and obstacles affect the distance actually travelled.
- [ ] Resolve displacement separately from interruption and stagger. Verify that a defender can give ground while keeping their guard and that a hit can interrupt an attack without moving the target. Avoid adding a second displacement when the reaction animation includes a step.

### Great Axe comparison

Repeat the same heavy hit at impact 80 on level, dry ground. Keep the starting positions and direction fixed. These example distances illustrate a heavy impact. Use the ordinary combo test below to tune light attacks separately.

| Target | Body and gear combined | Example displacement |
|---|---:|---:|
| Goblin | 35 kg | 90 cm |
| Lightly equipped rogue | 70 kg | 45 cm |
| Armoured knight | 110 kg | 25 cm |
| Same knight, braced | 110 kg | 5 cm |
| Troll | 350 kg | 3 cm |

- [ ] Compare the two knight trials to isolate bracing. Repeat from the side and behind to see when the planted stance should help. Repeat on mud and ice, then vary structural damage while holding the surface constant.

### Independent reactions and directions

| Example | Displacement | Reaction |
|---|---|---|
| Pommel Strike | None | Light stagger |
| Shield shove | High | Light stagger |
| Concussive hammer strike | Low | Heavy stagger |
| Charging shoulder bash | High | Heavy stagger |
| Magical repulsion | Very high | No stagger |
| Earthquake | None | Knockdown |

- [ ] Test a horizontal axe swing along the contact velocity, a shield bash away from the attacker, a shoulder charge along the run, an explosion away from its origin and a magical pull towards the caster. Allow a custom direction for special abilities. Preview the direction with an arrow before contact.
- [ ] Match the visible response to the distance. Try a weight shift or corrective foot placement for small movements, directional steps for moderate ones, and stumbling, sliding or falling for large ones. Check foot contact in slow motion. Stop or adapt the animation when a wall cuts a step short.
- [ ] Use the speed and direction remaining at the next collision. Compare a hard wall impact that adds structural damage or stagger, another character receiving some momentum, stairs that can cause a tumble, a ledge with a fall and a breakable obstacle. Check that a glancing contact can continue along a wall and that the same collision never applies twice.

### Game Lab tests

- [ ] In **Game Data → Calculations**, compare the existing fixed distances with impact-based movement. Show the source of each adjustment, including resistance and any cap. Keep skill direction and exceptions in the skill editor. Preview reaction steps alongside the trajectory in **Animation**.
- [ ] In **Playtest**, choose attacker, target, attack or chain and starting separation. Temporarily adjust impact, push strength, resistance, gear, bracing, facing and approach speed. Use the shared environment controls to select the surface, slope and obstacles. Provide individual resets and **Reset all**.
- [ ] Compare the same ordinary attack chain with pushback disabled and with subtle pushback. Start inside comfortable reach, then repeat at the edge of reach. Keep the target stationary except for hit reactions and use identical inputs. Log distance after each hit, remaining reach and whether the next strike connects without an extra step. Repeat with a shield shove to verify that deliberate separation still works.
- [ ] Draw the contact point, push direction, predicted path and actual start and end positions. Step through the replay. Log impact, resistance, predicted and actual distance, remaining speed at obstacles, guard state, stagger and time until control returns. Save paired presets without changing the source definitions.
- [ ] Repeat a shove into a second character on two computers. Check that both players see the same final positions, reactions and damage, with one application per contact.

## Block and parry as skills

- [ ] Define reusable **Block** and **Parry** skills under Defence alongside dodges and counterattacks. Equipment supplies compatible skills, the player picks a loadout and the selected skill owns its timing and effects. Derive availability from those skills and requirements. Check for redundant weapon flags or duplicated defensive stats.
- [ ] Use the same property groups for each defence skill. Include equipment requirements, animations, timing and windows, stamina, defensive properties, movement and turning, traits and effects, and follow-up actions. Share skills between compatible types and allow individual overrides.
- [ ] Try Basic Parry with compatible melee weapons, Precision Parry with swords, daggers or bucklers, Shield Parry with shields, Braced Guard with large shields and Unarmed Deflection with empty hands. A trait could enable Magical Parry. Show exactly which requirement is missing when a skill becomes unavailable.

### Weapon defence overview

- [ ] Under **Weapons → Skills**, filter for defensive skills. Show Parry and Dodge inherited from the Great Axe moveset. Derive availability from skills and their requirements. A stored block efficiency alone never grants Block.
- [x] Keep [Weapons → Defence](../../docs/screenshots/game-lab-weapon-defence.png) read-only. Show block and parry efficiency with a base, net change and total. Mark their combat use as planned. Expand each rating, how block, parry and dodge interact, and a worked example of percentage points versus a relative change.
- [x] On both pages, link the definitions supplying base values and the traits or modifiers that change them. Exclude unrelated entries, inactive grants and skill lists. Return to the same expanded explanation without changing the draft. [Check both overviews](../../tests/game_lab_weapon_design.gd) with separate pushback and block bonuses.
- [ ] Offer **+ Add defensive skill** in Skills and **+ Add defensive trait** in Traits using filtered pickers. Follow the links to edit the original rules. Keep defensive bonuses visible at their sources and test outcomes in Playtest.

### Holding a guard

- [ ] In **Animation → Defence**, edit raising, holding and lowering guard, receiving a hit, recovering and guard break. Show when protection begins and ends. Set movement, turning and cancellation by phase.
- [ ] On contact, test direction and coverage first. Use impact, defensive equipment, strength, stance, structural damage and traits to evaluate the block. Show absorption, stamina cost, remaining health damage and displacement separately. Show how block efficiency changes the cost.
- [ ] Start with 20 stamina against the same heavy axe hit. A sword costs 35 and ends at −15, a small shield costs 22 and ends at −2, and a tower shield costs 15 and leaves 5. All three protect against this hit. Only the tower shield holds guard afterwards.
- [ ] Try reaching exactly zero. Let this hit receive protection and break guard. If already exhausted, let the hit bypass guard while armour still applies. Check that repeated hits during the break neither restart the animation nor deepen stamina debt through another block.
- [ ] Compare Basic Block, Fortified Block (more protection, less mobility), Mobile Guard (faster movement), Braced Guard (resists displacement), Reflective Guard (returns damage), Perfect Guard (rewards raising guard just before impact) and Protective Stance (covers allies).

### Block before armour

- [ ] Resolve a successful block before armour. Confirm a valid guard, direction and coverage after checking dodge and parry. Calculate the stamina cost against the incoming attack. Apply the block to this hit even if paying that cost breaks guard. For example, 20 stamina − 35 leaves −15. The next hit bypasses guard during recovery and still encounters armour.
- [ ] For each damage type, take the incoming amount × (1 − block mitigation). Use the remaining physical total as **D** in Option C and the effective protection at the struck location as **P**. Keep calculations unrounded until the end. At 100% physical mitigation, physical health damage is zero, including against zero armour.
- [ ] Compare a 100-point physical hit, 60% block mitigation and 150 protection. Expect 100 without defence, 40 with only the shield and 40 with only armour. Applying armour first in the comparison gives 16. Blocking first leaves 40 for armour, so **40 × 40 / (40 + 150) = 8.42** health damage.
- [ ] Keep damage mitigation, impact mitigation and stamina efficiency separate on the block skill. Try these values with the same attacker, defender and hit. Higher stamina efficiency lowers the cost. Show the resulting cost in points separately from the temporary cost multiplier in Playtest.

| Block skill | Damage mitigated | Impact mitigated | Stamina efficiency |
|---|---:|---:|---:|
| Sword Block | 50% | 15% | 60% |
| Great Axe Block | 65% | 30% | 75% |
| Buckler Block | 70% | 25% | 80% |
| Round Shield Block | 90% | 50% | 100% |
| Tower Shield Block | 100% | 75% | 130% |

- [ ] Test a flaming sword dealing 80 slashing, 20 blunt and 40 fire. Block 100%, 80% and 25% respectively. Pass 0 slashing and 4 blunt to armour and 30 fire to fire resistance. Try Fireproof, Shock Absorbing and Spell Ward separately to see which components each changes.

### Playtest block settings

- [ ] Add independent temporary controls to **Playtest → Defence → Block**. Allow the full test ranges even when normal equipment has lower limits. Show each original value, current value and reset button. Include **Reset all** and restore the normal values on exit. Keep the saved skill, item and published game unchanged.

| Control | Test range | What to check |
|---|---:|---|
| Damage mitigation | 0–100% | Health damage that passes a valid block, with optional per-type settings |
| Impact mitigation | 0–100% | How much of the incoming impact reaches the defender |
| Structural damage mitigation | 0–100% | Additional reduction to structural damage derived from the remaining impact |
| Stamina cost multiplier | 0–300% | Zero cost, normal cost at 100% and triple cost at 300% |
| Pushback resistance | 0–100% | How far the defender moves after the block |

- [ ] Save four damage/impact comparisons. Try 50%/25% for partial protection, 100%/30% for a shield that transfers substantial force, 100%/75% for a defensive specialist and 100%/100% for full absorption. Hold stamina, structural and pushback settings constant, then vary each separately.
- [ ] At 100% damage and 30% impact mitigation, an impact of 80 still transmits 56. Confirm zero physical health loss on the block while stamina can fall, structural damage can build and pushback can move the defender. Compare one heavy hit with repeated hits until guard breaks. Avoid applying the same mitigation twice.
- [ ] Repeat from the front, outside guard coverage, during recovery and with no block. Confirm the override affects only qualifying blocks. In the combat log show incoming components, shield absorption, damage reaching armour, effective protection, health lost, transmitted impact, stamina, structural damage, displacement and guard state. Compare the same event on host and client.

### Block Penetration and transferred force

- [ ] Use the attack trajectory and guard coverage to distinguish a miss, an unguarded hit and contact with a shield or defending weapon. For a covered hit, resolve interception, transmitted force and any portion that reaches the body separately. Record the contact surface, body contact, transmitted impact, wound damage by type and whether guard broke. Health loss from force alone does not establish blade contact.
- [ ] Trial **Block Penetration** on specialised traits and skills. Expose eligible attack types, minimum impact, penetration strength and the percentage that passes the guard. Compare strength with the blocking skill's Guard Resistance. Try dagger 15, sword 30, great axe 40, buckler 50, round shield 70 and tower shield 90. Test just below, equal to and above each threshold. Keep armour penetration separate.
- [ ] Use a 100-point piercing spear thrust with at least 25 impact against a round shield with resistance 70. At strength 40 the shield stops the point. At strength 80 with 30% passing, send 30 piercing damage to the struck armour and resolve the remaining 70 against the block. The passing portion bypasses shield mitigation once. A 100% block setting still stops the entire intercepted portion.
- [ ] Compare the ordinary mitigation model with a transferred-force trial. When a blade stops on the shield, test converting remaining impact into blunt damage against the defender's armour. Replace the intercepted physical damage calculation for that portion so a single impact cannot deal both a cut and the same injury again as blunt damage. Keep elemental damage separate. Set the force damage multiplier to zero to isolate structural damage and pushback.
- [ ] In **Playtest → Defence → Block**, add temporary guard resistance, penetration strength, passing percentage and force damage multiplier controls. Visualise guard coverage and contact points. Force interception or penetration for comparison, then reset. Compare Guard Breaker increasing stamina cost, Reinforced Guard resisting penetration, Shock Absorbing reducing transmitted force and Hooked pulling the shield aside.

### Application Rules on each skill

- [ ] Under **Game Data → Skills → [selected skill] → Application Rules**, select the effect to configure. Show only relevant fields. Hide the tab when there are no applicable effects. Inherit defaults from the effect, mark local changes and provide plain-language help, **Restore defaults**, **Save** and **Cancel**. Test changing Guarantee Bleeding on Blood Curse without changing its healing reduction, other skills or the shared Bleeding definition.
- [ ] Choose the required contact, minimum qualifying damage and damage types, minimum transmitted impact, successful block or guard break. Let designers specify whether blocking, armour, status resistance and immunity can prevent this application. Show chance, duration, charges, who can exploit it (caster, allies or enemies) and whether success or a failed attempt spends a charge. An exception for status application leaves physical damage mitigation intact.
- [ ] Compare three starting configurations. Physical requires body contact and injury and uses the ordinary chance. Tactical requires body contact and guarantees the effect on an eligible target. For a guaranteed application on any connecting attack, count shield contact, waive the injury check and skip the ordinary chance roll. Respect immunity by default and test a deliberate immunity exception separately.
- [ ] For Serrated Strike, require body contact and at least 5 slashing or piercing damage for a 30% Bleeding roll. For a poisoned dagger, require body contact and at least 1 wound damage. Check full interception, transferred blunt damage, penetration stopped by armour, a penetrating wound and an unblocked wound. An eligible hit grants the normal roll unless a guarantee applies.
- [ ] Compare an electrified mace hitting a conductive shield with a wooden or insulated shield. Test a 50% discharge chance on a conductive contact. Try Burning, Frozen, Electrified or temporary Corrosion on the shield itself. For Concussive requiring 40 transmitted impact, start at 80. A 50% reduction leaves 40 and qualifies, while a 75% reduction leaves 20 and fails.
- [ ] Test **Expose Arteries** granting Vulnerable to Bleeding for five seconds. The next eligible wound from a bleeding attack guarantees Bleeding once. A miss or fully intercepted strike preserves the opening. Compare **Blood Curse** with an eight-second window, one charge, caster and allies allowed. Let a bleeding attack hitting a shield apply Bleeding even at zero damage. A miss preserves the charge. Compare Ritual of Blood within an area and Shadow Strike requiring a rear attack.
- [ ] In the inspector show each check, whether it passed or was bypassed, the rule source, final chance, actual application and charge consumption. Test ordinary rolls, guaranteed success, immunity, an already-active status and simultaneous allied hits. Let the host resolve one use of a shared charge. Confirm a rejected application preserves it under **Consume on success**.

### Calculation order comparisons still to test

- [ ] Separate checking eligibility from applying the damage multiplier. For 100 damage against 150 protection, Option C deals 40. Compare a double critical before armour (114.29) with doubling the result after armour (80). Apply [percentage penetration before flat points](#flat-points-and-percentages) in both critical hit trials.
- [ ] Compare status chance using structural damage before and after the triggering hit (40% → 70%). Show which value was sampled. Ensure an opening created after damage cannot retroactively amplify the hit that created it. Compare guaranteed application with and without an explicit immunity exception.

### Timing a parry

- [ ] Edit preparation, the active deflection window, success, miss, recovery and counterattack windows. Test charging stamina on the attempt. Show what happens when the input is early, on time or late and which attacks are eligible.
- [ ] Compare timing alone, a required deflection strength and a hybrid rule. In the hybrid trial, a well-timed dagger parry can redirect a troll's club while costing ground or structural damage. A knight with a large shield may hold position. Test the same hit and timing with both defenders.
- [ ] Compare Basic Parry with Precision Parry (narrow window, stronger counterattack) and Defensive Parry (wider window, smaller opening). Try Disarming Parry, Stunning Parry, Redirecting Parry, Magical Parry and Absorbing Parry for disarm, stagger, sideways redirection, spell deflection and stamina recovery respectively.
- [ ] Test Desperate Parry as a learned exception while exhausted. Try restoring a little stamina on success and check whether the player can afford the follow-up. Compare a manually triggered Riposte with Counterstrike, which attacks automatically after success.
- [ ] Assign Reinforced to reduce structural damage on block, Deflecting to improve deflection, Braced to resist pushback and Spell Deflection to enable eligible spells. Test Riposte unlocking a counterattack, Stamina Siphon restoring stamina on parry and the attacker's Shield Breaker increasing the cost of blocking. Confirm each triggered effect fires once from its source.

## Combat Skills window and progression

Prototype the player window under **Game Lab → Characters**. Give the lab extra controls to simulate levels, proficiency and temporary traits. The player window should explain available choices and their consequences.

### Loadout and skill availability

- [ ] Provide **Combat Loadout**, **Combos**, **Passive Skills**, **Traits**, **Modifiers** and **Proficiency** views. Show equipped gear, compatible choices, animations, descriptions, requirements and effects. Start with dedicated slots. Compare flexible slots later, such as a rogue exchanging Block for a second parry or a knight exchanging Dodge for Brace.
- [ ] Equip an Iron Sword and Round Shield. Offer Sword Block, Sword Parry and Riposte alongside Shield Block, Shield Parry, Shield Bash and Brace. Compare Shield Block + Sword Parry + Riposte with Shield Block + Shield Parry + Shield Bash. Use the selected equipment's hand and animation for each action.
- [ ] Remember choices per equipment loadout. Remove the shield and fall back to Sword Block while keeping Sword Parry. If no compatible option exists, show the empty slot and explain why. Restore the shield and verify the previous choices return.
- [ ] Distinguish locked, available to learn, learned, temporarily granted, equipped and currently unavailable skills. Explain grants from equipment, proficiency, class, subclass, race, trainers and traits. Equip Frostbite and verify that Frozen Cleave appears in [Available skills](#available-skills-and-default-assignments) without replacing any assigned skill.
- [ ] Try Quick Slash, Heavy Attack (Overhead Strike), Shield Bash, Shield Block, Sword Parry and Sidestep. Preview a Slash → Thrust chain, Controlled Momentum using passive capacity and locked slots with their unlock requirements. Try a character who knows 30 techniques but can equip only eight.
- [ ] Under **Game Data**, configure slot categories, requirements, progression, default loadouts, passive capacity and combo length. Expand options through branches, contextual actions and passives while keeping basic inputs consistent.

| Progression trial | Examples to unlock |
|---|---|
| Character level | Basic actions at 1, initial passive capacity at 5, extra special attack at 10, combo chain at 15, defensive slot at 20 and more passive capacity at 25 |
| Sword proficiency | Untrained gives Basic Slash and Basic Block. Novice adds Heavy Slash and Basic Parry. Adept adds Thrust and Riposte. Expert adds Precision Parry and Feint. Master adds Disarming Parry and Master Strike. |
| Class and subclass | Special techniques, passives, transitions, finishers and conditional rules |

- [ ] Give a high-level character an unfamiliar sword. Confirm extra capacity still requires compatible techniques. Generate NPC loadouts with the same rules using gear, class, subclass, proficiency and personality. Compare a novice bandit with a master swordsman.

### Traits, modifiers and previews

- [ ] Group traits by source. Try Mountain Born and Natural Resilience (race), Heavy Armour Training and Defensive Specialist (class), Battle Hardened and Fear of Fire (acquired), Crushing and Reinforced (equipment), and Blessed with 2 min 30 sec remaining (temporary). Explain how each is gained, changed or lost. Use passive capacity for selectable abilities and show the traits they grant.
- [ ] Show the difference between using Shield Bash, equipping Shield Mastery, gaining Reinforced, receiving +20% block efficiency and triggering 10 stamina recovery on a successful block. Let passive skills grant traits that bundle modifiers, rules and triggered effects.
- [ ] Filter modifiers by offence, defence, movement, resources, resistances, utility and positive or negative effects. Show the sign, source and stacking rule for each contribution. Try interrupt resistance 30 base + 10 Mountain Born + 15 Heavy Armour Training + 20 Plate Armour + 10 Defensive Specialist = 85. Test additive attack speed at 100% + 10% Haste − 20% Chilled = 90% before choosing a stacking rule.
- [ ] Preview Shield Mastery → Controlled Momentum before confirming. Compare block efficiency 120% → 100%, windup turning allowance 100% → 115% of its base and Heavy Attack stamina cost 30 → 27. Cancel and verify all values and assignments are restored.

### Passive skills and shared capacity

- [ ] Under **Game Data → Skills**, choose Active or Passive. For a passive, choose Permanent or Equippable. A passive needs no manual input. It can grant a trait, modifier, triggered effect or skill. A trait describes a characteristic that several sources can share. A passive is an ability a character can learn and develop.
- [ ] Use property groups for General, Requirements, Modifiers, Traits, Effects, Conditions, Granted skills, Progression, Tags and References. Show capacity cost only for equippable passives. Skip attack animation, collision and playback requirements for passives. A granted active skill keeps its own requirements.
- [ ] **Permanent passives** work once learned whenever their requirements are met. They consume no capacity. Try basic armour training, basic weapon familiarity, swimming, herbal knowledge and riding. Keep a learned passive when the character changes equipment. Show why it is inactive and when it will work again.
- [ ] **Equippable passives** draw from one shared point budget. Try Shield Mastery, Controlled Momentum, Opening Maker, Escape Artist, Bloodlust and Elemental Affinity. In **Characters → Passive Skills**, show learned, equipped and inactive abilities, individual costs and remaining capacity. Preview the change before **Save** and let **Cancel** restore the original build.
- [ ] In Game Data, adjust capacity by level and try class or subclass discounts for selected categories. Show the original cost, discount and final cost. Test a respec or lost discount that leaves a build over budget. Flag the affected selection and offer a way to rebalance it without forgetting learned skills.

#### Example with ten capacity points

| Equippable passive | Cost |
|---|---:|
| Shield Mastery | 3 |
| Controlled Momentum | 2 |
| Bloodlust | 4 |
| Escape Artist | 2 |
| Advanced Weapon Familiarity | 1 |

- [ ] Equip Shield Mastery, Controlled Momentum, Bloodlust and Advanced Weapon Familiarity for 10/10. Adding Escape Artist would cost 12/10. Explain the two-point shortfall and preview swapping out Controlled Momentum. Keep basic weapon familiarity as a separate permanent benefit.

#### Shield Mastery progression

- [ ] Require a shield and 30 shield proficiency. Try a standalone build with 15% lower block stamina cost, 20% pushback resistance, Reinforced Guard and five stamina restored on a perfect block. Unequip and re-equip the shield. Confirm each benefit disappears and returns once.
- [ ] Compare that build with a separate five-rank progression. Use the highest unlocked value for each upgraded bonus. At rank 4 a 100-stamina block costs 80. Check that earlier reductions do not accumulate on top of it.

| Rank | Benefit |
|---|---|
| 1 | Blocking costs 5% less stamina |
| 2 | Increase the saving to 10% |
| 3 | Add 15% pushback resistance |
| 4 | Increase the stamina saving to 20% |
| 5 | Restore five stamina on a perfect block |

- [ ] Explore two later branches. Guardian improves stability and stamina efficiency and protects nearby allies. Retaliation reflects damage, strengthens counterattacks and improves Shield Bash impact. Preview the requirements, capacity and benefit changes for each branch.
- [ ] In cooperative Playtest, compare Opening Maker extending an ally's opportunity, Opportunist increasing the follow-up damage and Coordinated Assault restoring stamina to both participants. Try Protector near a blocking ally, Field Medic for healing and structural recovery, Elemental Conductor for allied elemental combinations and Last Stand when an ally is incapacitated. Check source attribution and expiry on both clients.

#### Future migration from Perks

- [ ] Migrate existing Perks into Passive Skills and retire the separate Perks category. Preserve permanent definition IDs, character links, effects and existing access when loading shared definitions or older saves. Verify a second import creates no duplicates.
- [ ] Reserve **Riposte** for the counterattack. Give the existing perk a descriptive passive name such as **Parry Recovery**. Preserve its link to Recover after parry (+10 stamina). Test it alone, with the Ring of Endurance and after removing each source. Preserve the current single payout for the shared effect unless its stacking rule explicitly changes.

### Subclasses and the Combo Builder

- [ ] Reuse transitions and chains from Game Data. Weapon types provide the starting moves, individual weapons add exceptions, proficiency opens techniques and longer chains, levels add capacity, and classes and subclasses grant skills, transitions, finishers or rules. Check pose and momentum compatibility before unlocking any link.
- [ ] Let players name chains, choose follow-ups, branches and finishers, preview the animation and inspect cost, bonuses and locked requirements. Try Quick Slash → Underhand Swing → Overhead Strike with a fourth step locked until Master. After Heavy Attack, show Underhand Swing available, Overhead Strike requiring Expert, Shoulder Charge requiring Berserker, Defensive Parry requiring Weapon Master and Ground Slam requiring Guardian.
- [ ] Compare three characters with the same Iron Great Axe. Give each only their own compatible transitions and test the same loadouts with NPCs.

| Subclass | Example chain | What to test |
|---|---|---|
| Berserker | Heavy Attack → Underhand Swing → Overhead Strike → Executioner | Consecutive hits build rage and structural damage, lower chain stamina cost and empower the finisher against vulnerable targets. Try extending the chain on a kill. |
| Guardian | Successful Block → Pommel Strike → Heavy Attack → Ground Slam | Open from defence, resist interruption during selected attacks and push nearby enemies away with the finisher. |
| Weapon Master | Heavy Attack → Feint → Quick Strike, Underhand Swing or Defensive Parry | Branch into a different attack or defence. Check hand placement and momentum on every branch. |

- [ ] Show the source of each bonus. Heavy Attack deals structural damage, following Underhand Swing improves impact, completing three attacks restores stamina, a subclass grants rage, a passive reduces finisher cost and a trait builds bleeding on consecutive hits against the same target. Check each trigger independently and avoid counting a bonus twice.
- [ ] Try a Duelist starting a chain after a parry, a Rogue continuing through a dodge, a Battlemage weaving spells between swings and a Paladin spending holy energy on a finisher. Verify what breaks or preserves each chain after a miss, an interrupt or an equipment change.

## Cooperative combat and critical hits

**A team can plan an opening or react to one.** Once a player meets the follow-up conditions, grant the stated reward without a second chance roll. The numbers below are starting points for Playtest.

### Two ways to create Exposed

- [ ] **Planned opening.** A warrior calls out Crushing Blow. The rogue moves behind the knight and signals readiness. A qualifying Crushing Blow applies Exposed for four seconds with 100% certainty. Backstab from behind during that window deals 200% of normal damage and consumes Exposed. Check that the guaranteed setup still requires the warrior to land the skill.
- [ ] **Unexpected opening.** Give the warrior's mace a Concussive trait that can apply the same Exposed status on a regular hit. When it triggers, the rogue recognises the cue, moves into position and earns the same guaranteed critical. An unrelated hit or a Backstab from the front should leave the opening available.
- [ ] In **Game Data → Traits**, try an on-hit trigger with minimum impact 25, no minimum structural damage, 5% base chance, 50% maximum, four seconds of Exposed and a three-second internal cooldown. Show the probability at the target's current structural damage on an editable curve. Give guaranteed skills a 100% setting after their conditions pass.
- [ ] Compare the following curve against a flat chance. Try a support unit restoring structural damage and check whether the party notices fewer openings. Compare chances per hit and openings per minute for slow and fast weapons.

| Target structural damage | Chance per eligible mace hit |
|---|---:|
| 0% | 5% |
| 25% | 10% |
| 50% | 20% |
| 75% | 35% |
| 100% | 50% |

- [ ] Try other inputs separately. Low health can enable executions, low stamina can increase guard breaks, stronger impacts can cause fractures and existing bleeding can encourage a deep wound. Compare proficiency and successive hits as additional ways to create openings.

### Choosing a follow-up

- [ ] Let each skill specify its required status, position, source restrictions, reward and whether it spends the opening. Let a solo character use their own setup by default. Try an optional **Applied by ally** condition for specialised team skills. Preview the choices different players have against the same Exposed target.

| Follow-up against Exposed | Reward to test |
|---|---|
| Rogue's Backstab from behind | Guaranteed critical for double damage |
| Warrior's Heavy Attack | Extra structural damage |
| Mage's Lightning Bolt | Stronger stun |
| Archer's Piercing Shot | Ignore part of the armour |
| Guardian's Shield Bash | Guaranteed interruption if the target is susceptible |

- [ ] Compare a single use of Exposed, ten seconds of Armour Fractured, three charges of Marked, Chilled turning into Frozen and a second crushing hit extending Exposed. Define when eligibility is checked and when charges are spent. Test a miss, an expired window and two allies hitting at once. Let the host award a single-use opening only once.
- [ ] Preserve the existing sweep example as a comparison. An ally starts an overhead attack during the prone opening, lands it just after the window closes and deals double damage once. Compare checking at windup with checking at contact for new statuses. Explain the chosen timing in the skill preview.
- [ ] Try critical rewards for a well-placed weak-point hit, a finisher against a staggered target, a riposte after parrying and an ambush against an unaware enemy. Compare a frozen target shattering under a heavy blow. Test random critical hits as an optional trait or skill. Show whether a conditional bonus takes priority if both qualify.
- [ ] In **Weapons → Damage**, show **Critical chance** and **Critical damage** as two separate properties that can accept modifiers once supported. For now, keep both visible, greyed out and disabled. Preserve any saved values. Explain beside the fields that the current melee critical depends on the attack and the enemy’s condition. Neither weapon setting controls it yet.
- [ ] Distinguish the character stat default of 5% critical chance from the weapon field and the optional Playtest rule that makes every fifth hit deal 150% damage. In the current game, start an overhead attack during the opening after Sweep. The first qualifying hit consumes the opening and deals double damage. Keep the proposed Backstab trial separate. Show the rule that actually triggered.

### Other team interactions

- [ ] Try Crushing → Armour Fractured → stronger physical hits, Serrated → Bleeding → enhanced blood skills, Hooked → Off Balance → easier knockdown, Piercing → Deep Wound → stronger poison, Frostbound → Chilled → stronger shatter and Electrified → Disoriented → easier interruption. Let water magic or terrain apply Soaked for a lightning follow-up. Try a ranger marking a target for precision attacks.
- [ ] Test **Opportunist** for extra damage against an ally's setup, **Opening Maker** for longer windows near teammates, **Coordinated Assault** for stamina returned to both participants and **Team Execution** for a nearby ally bonus on a cooperative kill. Record who created and who used the opening.
- [ ] Try a guardian creating an opening, an assassin exploiting it and a weapon master extending it. Reverse the roles against a goblin mace fighter and an assassin. Verify that the player can recognise the threat and respond before the assassin reaches their back.

### Feedback and Playtest

- [ ] In each status's **Feedback** group, choose reaction animation, visual effect, sound, icon and duration display. Let designers preview the affected character's view, the attacker's view and a nearby ally's view. Offer highlights only for compatible equipped abilities. Distinguish an available opportunity from a condition still missing, such as getting behind the enemy.
- [ ] Give both paths a readable physical reaction and status indicator. For planned setups, let players coordinate through voice or a contextual ping and confirm success through the normal hit feedback. For chance triggers, try a distinct sound and subtle visual cue so an ally looking elsewhere can react. Keep a visual cue available with audio off.
- [ ] Compare an open guard for Exposed, stumbling for Off Balance, a temporary visual cue on the affected piece for Armour Fractured, a head shake for Disoriented, heavy breathing and a lowered weapon for Exhausted, and a distinct magical mark for Condemned.
- [ ] Repeat the same encounter solo, with two players using voice and with two players using only in-game cues. Compare minimal interface, status icons and compatible skill highlights. Use a repeatable random seed or force a trigger for rehearsal. Log eligible hits, rolled chance, source, remaining time, attempts, successful follow-ups, missed opportunities and final damage. Verify that both players see the same consumption and reward.

## Physical damage and armour calculations

Use **Option C** as the first model to test. The numbers below are tuning examples. Keep penetration, critical hit stacking and the final balance of sharpness bonuses open for separate decisions.

### From weapon to incoming hit

- [ ] In **Game Data → Calculations → Damage & Armour**, show the weapon type, material, local overrides, selected skill, attributes, sharpness and contact modifiers in order. Offer defaults, reset and a before/after preview. Keep health damage separate from impact, structural damage and the chance to create a team opening.
- [ ] In **Weapons → Damage**, automatically calculate **Base damage** by multiplying the base damage of the weapon type by the damage multiplier of the material. Show both inputs. Verify that changing only the [weight multiplier](#weapon-material-and-weight) leaves damage unchanged.
- [ ] Let a designer override base damage on one weapon. Show the automatic value alongside the change. **Restore base** or manually entering the current automatic value restores inheritance. Change the type or material again and check that the weapon follows it.
- [ ] Include attribute scaling under **Damage modifiers** in **Weapons → Damage**. Show which attribute affects damage and where the rule comes from. Editing a Strength bonus here and following it to the modifier editor should open the same rule.
- [ ] Keep the weapon damage breakdown [independent of the wielder](#inspecting-a-weapon-on-its-own). In **Playtest**, reuse the attack preview with character and attack selectors. Previewing Erik with the Iron Great Axe should leave his saved equipment and the weapon definition unchanged.
- [ ] Use the planned [cooperative combat examples](#cooperative-combat-and-critical-hits) to check the preview when status conditions are supported. Show which status an attack can apply, which status it needs and whether it consumes that status. Explain an ally requirement only when the rule specifies one. Keep live timing and coordination tests in Playtest.
- [ ] Apply eligible traits and modifiers through the shared damage calculation. Keep attack multipliers in **Skills → Damage**. Check that wear changes the attack result while preserving base damage. With no other bonuses or defences, an axe with 80 base damage at 50% effectiveness deals 40 on a 100% attack and 48 on a 120% attack. Its base damage remains 80.
- [ ] Multiply weapon type damage by the material factor. Try dagger 30, sword 50, great axe 80 and warhammer 70 with iron ×1, steel ×1.2 and mithril ×1.4. An iron great axe gives 80. Try Light Attack at 70% (56), Heavy Attack at 120% (96), Pommel Strike at 25% (20) and Executioner at 150% (120).
- [ ] Start with a combined attribute bonus of up to 25% and compare caps of 20% and 30%. Try Strength/Dexterity shares of 20/80 for daggers, 50/50 for swords, 90/10 for great axes, 100/0 for warhammers and 40/60 for bows. These shares divide one bonus. Check that improvements to attributes leave animation speed unchanged.
- [ ] Use the armour covering the struck body part. A bare head receives no protection from a breastplate. Treat padding as part of the equipped piece. For this trial leave the whole-set slot weights in the earlier armour example at ×1. A helmet's smaller area alone should not reduce its protection against a direct hit.

### Option C and mixed damage

- [ ] Let **D** be incoming physical damage and **P** the protection against that damage type. Health damage is **D × D / (D + P)**. Return zero for zero incoming damage and the full hit for zero protection. Keep intermediate values unrounded. Compare flat absorption, fixed percentage reduction and Option C on the same target. Graph damage taken, damage absorbed and hits to defeat.
- [ ] At 100 protection compare hits of 20, 50, 100 and 200. Option C gives 3.33, 16.67, 50 and 133.33 health damage. Against 150 slashing protection, four hits of 25 deal 14.29 in total before rounding, two of 50 deal 25 and one of 100 deals 40. Check whether faster builds still contribute through openings, poison or bleeding.
- [ ] Apply each armour factor once. Give the following constructions equal base protection of 100 to isolate their differences. A plate factor of 150% means 150 protection points in this example.

| Construction | Slashing / piercing / blunt protection | Health damage from a pure 100-point hit in the same order |
|---|---|---|
| Padded | 80 / 70 / 120 | 55.56 / 58.82 / 45.45 |
| Chainmail | 120 / 80 / 60 | 45.45 / 55.56 / 62.50 |
| Plate | 150 / 130 / 90 | 40.00 / 43.48 / 52.63 |

- [ ] For mixed hits, test each component as **component damage × D / (D + protection against that component)**, then sum. Try a trait converting 30% of a 100-point slashing hit to blunt. Against plate the hit gives 70 × 100 / 250 + 30 × 100 / 190 = 43.79. Verify that splitting damage against equal protections leaves the total unchanged. Resolve elemental damage separately against its resistance.

### Primary damage type and additional damage

- [x] Share [one weapon damage calculation](README.md#compare-weapon-damage-in-stats-and-damage) between **Stats** and **Damage**. Show base, source, change and total. On 80 slashing, Heavy Hitter at +10% gives 88. A +10 base modifier makes that 90 + 9 = 99. Exclude wielder bonuses.
- [x] Edit the same modifier or exposed trait value from either window. Test confirm, cancel, automatic inheritance, individual resets, locked values, sibling axes and save/reopen. Verify that only the chosen range endpoint resets on a directly assigned trait. RPG-171 shows the proportional result when conversions exceed 100% in either window.

- [ ] Choose exactly one **Primary physical damage type** on each weapon type. Try Great Axe with Slashing. In **Weapons → Damage**, show **Slashing · Inherited from Great Axe** as read-only during creation and editing. Allow the base amount to be overridden and reset. Verify that a change on the type reaches every axe, including one with a different base amount.
- [ ] Allow [direct modifiers](README.md#add-frost-damage-to-the-iron-great-axe) and [traits](#weapon-traits-and-linked-properties) to provide permanent [damage additions and conversions](#damage-modifiers-in-the-trait-editor), including other physical damage types. Assign a trait on the weapon or inherit it from its type or material. Show each damage type, amount, linked source and the total before defences. Keep the primary type visible even after full conversion.
- [ ] Try three separate traits on an axe with 80 slashing. Adding 20 flat frost gives 80 slashing and 20 frost. Adding 20% of base damage as frost gives 80 slashing and 16 frost. Converting 20% to frost gives 64 slashing and 16 frost. At 100% conversion, all 80 points are frost.
- [ ] Give Frostbite 80 slashing. Inherit Heavy Head from Great Axe (+20% of base as blunt) and assign Deep Freeze (+20% of base as frost and 40% frost penetration). Check for 80 slashing, 16 blunt and 16 frost, totalling 112. Use 96 physical damage for armour. Show frost penetration separately. Save and reopen, then remove Deep Freeze. Both its frost damage and penetration disappear. Heavy Head remains.
- [ ] In **Skills → Damage**, inherit the primary type by default. Allow a skill to change it for one attack. Try a slashing sword with Thrust (piercing) and Pommel Strike (blunt). Check that a subsequent ordinary slash still deals slashing damage. In Playtest, let a temporary status add or convert damage until it expires. Neither action changes the weapon definition.

### Damage modifiers in the trait editor

- [ ] In **Game Data → Traits → Add damage modifier**, ask **What should this modifier do?** Show only the settings used by that choice. Use the [shared calculation system](#a-predictable-calculation-order). Compare the following choices separately on an Iron Great Axe with 80 slashing damage.

| Choice | Example settings | Damage before defences |
|---|---|---|
| Increase or decrease existing damage | Increase blunt damage by 25% | 80 slashing. The axe has no blunt damage to increase. |
| Add damage | Add 20 blunt, or choose a range of 10–20 blunt | 80 slashing plus 20 blunt, or 80 slashing plus 10–20 blunt |
| Gain additional damage from another damage type | Gain 25% of slashing damage as blunt | 80 slashing plus 20 blunt |
| Convert damage into another damage type | Convert 25% of slashing damage to blunt | 60 slashing plus 20 blunt |

- [ ] Where a modifier reads existing damage, allow one type such as **Slashing**, **Piercing**, **Blunt** or **Frost**, or a category such as **All physical damage**, **All elemental damage** or **All damage**. For additions and conversions, specify the single damage type produced. Try Deep Freeze gaining 20% of all physical damage as frost on an axe, spear and hammer.
- [ ] Keep an increase or decrease visible when its damage type is missing. Show “This axe has no blunt damage to increase.” Add a second trait granting 20 blunt and check that the existing 25% increase now gives 25 blunt. Remove that trait and verify the bonus stops applying. The original 80 slashing stays unchanged.
- [ ] Let the trait designer expose [numeric settings](#assign-a-trait-and-override-individual-settings) such as amounts, range limits and percentages. Keep the behaviour, source category and damage types on the trait definition.
- [x] When eligible conversions exceed 100% of an original type, warn and distribute the available amount proportionally. Preserve requested values and show effective shares. See [the modifier checks](#modifier-editor-acceptance-checks).

### Verify damage origin

- [x] Agree on the [damage origin rule](README.md#damage-origin) for both conversion and additional damage. Track origin automatically in the shared calculation.
- [ ] Run the two Frostbite examples separately. Expect **155** for conversion and **175** for additional damage. Show original frost separately from frost that started as slashing. Verify the breakdown in Stats and Damage and compare equivalent inputs in Playtest when supported.
- [ ] Combine both rules on 80 slashing and 10 frost. Each reads the same 80. With +50% physical and +50% frost, expect 60 slashing, 15 original frost, 80 converted frost and 40 additional frost, totalling **195**. Reverse the order and verify identical results.
- [ ] Test a single +20% All damage modifier on a 20-point portion gained from slashing with no other increases. Expect 24, even though both types match. Check independent grants separately.
- [ ] Start with 80 slashing and 10 frost and gain 10% of All damage as frost. Verify exactly 9 additional frost. Test circular combinations and confirm no generated portion feeds another gain or conversion in the same calculation.
- [ ] Verify physical armour affects the remaining slashing only. Frost resistance applies to all final frost portions regardless of origin.

### Sharpness as an optional trait

- [ ] In **Game Data → Traits**, create **Sharpenable** for weapon types or individual weapons such as swords, axes, daggers and spears. Show a sharpness meter only when the trait is present. Try a mace, warhammer, staff and bow without the trait and verify they require no upkeep.
- [ ] Start with 100 maximum sharpness, a 20% maximum bonus and a loss of 0.5 points per qualifying hit. Let designers select eligible damage types, such as slashing and piercing. Show defaults, current values, a reset button and a preview. Store current sharpness on each weapon instance. At zero, the weapon remains usable at its full base damage.
- [ ] In Playtest, set sharpness to 0%, 25%, 50%, 75% and 100%. For a 100-point slash, expect 100, 105, 110, 115 and 120 damage before armour. Verify that blunt and elemental components receive no sharpening bonus. Compare the same axe at both extremes. Keep physical impact, structural damage, skills and cooperative status opportunities unchanged.
- [ ] Try whetstones, camp sharpening and blacksmiths. Compare **Ever-Sharp** (retains sharpness), **Edge Retention** (slower loss) and **Honeable** (extra sharpening bonus). Keep **Coatable** available separately for oils, poisons and temporary enchantments.
- [ ] Reproduce a single-type Steel Great Axe trial at 50% sharpness. Type 80 × steel 1.2 × Heavy Attack 1.2 × attributes 1.2 × sharpening 1.1 × velocity 1.05 = 159.6672 incoming. Against 150 slashing protection this gives **82.33** health damage. Then enable the mixed split and compare.

### Contact quality and build variety

- [ ] For slashes, try a small velocity adjustment. For thrusts, start with optional sharpness, penetration and positioning. For blunt hits, compare measured impact with the expected impact for that attack. Test a ±20% limit on the blunt adjustment. Avoid multiplying by mass or velocity again when impact already includes both.
- [ ] Compare direct velocity scaling off and on. At 50%, 75%, 100%, 125% and 150% of the intended contact speed, try −10%, −5%, 0%, +5% and +10% damage. Use a valid reference speed for the attack, with a neutral fallback. Check combined bonuses and confirm global slow motion leaves damage unchanged.
- [ ] Compare three great axe builds with the same equipment. Try Heavy Hitter for strength, Momentum Mastery for a velocity bonus cap of 25% and Perfect Timing for peak contact. Test Controlled Swing for reduced penalties, Crushing Momentum for an Exposed opportunity, Kinetic Transfer for structural damage and Charging Blows for forward movement. Check that a faster playback rate cannot add the same benefit twice.
- [ ] In **Animation → Contact Analysis**, display actual and reference speed, impact, hit point, surface angle and damage breakdown. Draw the intended cutting direction in green, travel in yellow and flag poor alignment in red with a text label. Compare a 14.2 m/s hit with a 12 m/s reference. A 5 kg weapon gives an impact score of 71.
- [ ] Keep edge alignment, thrust alignment and surface angle diagnostic at first. Compare the cutting direction or grip-to-tip axis with travel. A simple cosine preview gives 100%, 87%, 71% and 0% at 0°, 30°, 45° and 90°. Inspect drawing cuts, flat strikes and tip-first contact separately. Fix unintended poses before testing ±10% alignment effects or proficiency that softens errors. Keep player precision tied to positioning, skills and statuses.

## Baking animation data and testing multiplayer performance

### Bake once and check against live animation

- [ ] In Game Lab, sample the authored attack through its phases. Save reference velocity, edge and thrust alignment, trajectory, reach, height and angles as curves in a Godot resource. Identify the clip, rig, weapon geometry, grip and timing used. Flag stale curves after edits and rebuild affected profiles before publishing.
- [ ] Scrub this example Great Axe Heavy Attack at the listed times and between samples. Show reference impact as a preview for a 5 kg weapon. Derive impact from the equipped mass and adjusted speed once. At 60% progress, 15.8 m/s × 5 kg gives 79.

| Attack progress | Reference speed | Edge alignment | Reference impact |
|---|---:|---:|---:|
| 40% | 6.2 m/s | 85% | 31 |
| 50% | 11.4 m/s | 93% | 57 |
| 60% | 15.8 m/s | 98% | 79 |
| 70% | 13.2 m/s | 94% | 66 |
| 80% | 7.6 m/s | 81% | 38 |

- [ ] During play, look up the curve at the current animation time. Keep actual collision, active windows, contact location, movement and target state live. Verify the same swing at multiple distances, with different grips, a moving target, a mid-swing slow and an interrupted blend. Compare full sampling, baked lookup and a simple baseline. Check for missed contacts and double-counted motion before choosing the runtime approach.
- [ ] Let the local player see the swing immediately. Have the host validate the action, resolve contact, apply damage, statuses and reactions, then confirm outcomes to clients. Use shared definitions and animation timing for visuals. Measure the traffic required for attack and result messages without streaming individual bones, analysis curves or each intermediate calculation.

### Playtest performance monitor

- [ ] Record a repeatable scenario, loadouts, random seed, host and client hardware, build, run length and graphics settings. Repeat each case with live sampling and baked data. Turn detailed overlays off for timing runs. Use independent clients on at least two computers to check replication and input responsiveness.
- [ ] Compare four players against one boss, four against twenty enemies, fifty NPCs fighting each other, simultaneous area attacks and hundreds of active effects. Increase one load at a time. Include a shared Exposed opening with two allies attempting the same follow-up.
- [ ] Start on a local network and add latency, jitter and packet loss separately, then together. Record host physics time, combat processing time, client frame time and FPS, incoming and outgoing bytes per second, input-to-animation delay and contact-to-confirmation delay. Compare median and 95th percentile times plus the worst spikes against the chosen frame and physics budgets.
- [ ] Save paired results. Compare confirmed hits, damage, stagger, status duration, opening consumption and final health across machines. Flag duplicate hits, lost reactions, disagreement and visible corrections. A faster run that changes the outcome needs investigation.

## Armour penetration and team armour reduction

- [x] Grant weapon penetration exclusively through traits, including traits supplied by weapon types or materials. **Weapons → Damage → Penetration from traits** lists each source and opens its assignment. Set the defence and percentage, points or both in the trait definition. Allow individual numeric overrides when exposed. Reset each number independently.
- [ ] Test Frostbite with 10 points and 15% penetration against physical armour and a separate 20% penetration against frost resistance. Verify that changing one entry leaves the other defence untouched. Use the same [percentage-first rule](#flat-points-and-percentages) for each defence.
- [x] Preserve older weapon and type values as trait grants. [Verify](../../tests/game_lab_weapon_design.gd) that explicit zeroes, inherited values and saved variants survive a round trip. Check both locked and modifiable penetration on the trait.
- [ ] Show the resolved penetration values for the attack in Playtest once combat evaluates armour and resistances. Keep the weapon breakdown independent of characters and live effects.
- [ ] Try a material trait, a concentrated thrust, proficiency, the Knowledge of Armour passive, an enchantment and a bonus against Exposed. Piercing damage already uses the armour's piercing protection. Require an explicit source for any extra penetration. Leave hardness, sharpness, contact angle and velocity as possible future experiments.
- [ ] **Penetration** lets one attack ignore protection. **Armour reduction** weakens the target's protection for everyone within the status's scope. Track the affected body part and duration. Verify the reduction expires even if the wearer remains unstable.

### Flat points and percentages

Use the [shared calculation settings](#automatic-grouping-by-property) for armour penetration. Default to **Remaining percentage** for both increases and decreases in percentage penetration and **Add together** for both directions in flat points. Limit percentage penetration to 0–100%. Start without specialised groups. Keep these defaults configurable outside the weapon form.

- [ ] In **Game Data → Calculations → Damage & Armour**, compare ignoring 40 points with ignoring 40% of the current protection. Show the protection remaining before Option C. Clamp protection at zero so excess penetration cannot amplify a hit against an unarmoured target.

| Starting protection | After 40 points | After 40% |
|---:|---:|---:|
| 30 | 0 | 18 |
| 100 | 60 | 60 |
| 200 | 160 | 120 |
| 400 | 360 | 240 |

- [ ] Apply shared armour reductions first. For each defence, apply the combined percentage penetration for this attack, then subtract flat penetration points. Stop at zero protection and use the result to calculate damage. Test 150 protection with a skill that ignores 40% and a weapon trait that ignores 20 points. Expect 150 → 90 → 70 regardless of equip order.
- [ ] Try **Armour Piercer** (15% ignored), **Needle Point** (thrust bonus), **Exploit Weakness** (bonus against Exposed) and **Relentless Strikes** (repeated hits on the same body part). Compare **Sunder** (chance of shared reduction), **Corrosive** (gradual reduction) and **Ethereal Edge** (part of the damage bypasses physical armour). Show the difference between ignoring protection points and bypassing armour with a portion of the damage.

### Warrior and rogue against a knight

- [ ] In Playtest, give the knight 200 piercing protection on the chest. The warrior applies **Armour Fractured** for 25% shared reduction. Everyone now faces 150 protection on that area. The rogue's thrust ignores 40% of the remaining 150, leaving 90 for that attack. Keep the incoming hit at 100 piercing damage throughout and disable other bonuses.

| Trial | Protection used for this hit | Health damage using Option C |
|---|---:|---:|
| Ordinary hit | 200 | 33.33 |
| Warrior's reduction only | 150 | 40.00 |
| Rogue's penetration only | 120 | 45.45 |
| Both together | 90 | 52.63 |

- [ ] Switch back to the warrior during the status and verify the chest still has 150 protection against an ordinary hit. Check that the helmet is unaffected. After expiry the chest returns to 200 for the warrior and 120 for the rogue's penetrating thrust. Compare the combat log on both clients and show which ally created the opening.

## Modifier stacking and reusable stacking groups

A group compares effective contributions to the same stat on one target. A [status](#status-stacking-and-reapplication) first resolves its own stacks into a value for that stat. The group selects and combines eligible values, then applies its combined limit. Apply final stat limits after accounting for other groups and ungrouped modifiers. Game Lab defines and previews the rules. Gameplay tracks active instances and timers and runs the shared calculations.

### A predictable calculation order

RPG-158 adds the [shared calculation](../../game_data/stat_calculation.gd), [stat dependencies](../../game_data/stat_graph.gd) and [static inspection](README.md#stat-calculations-rpg-158). RPG-162 adds the [formula library](README.md#formula-engine-rpg-162) under Calculations. RPG-166 adds [group matching](../../game_data/stacking_groups.gd) and [shared stacking calculations](../../game_data/stack_math.gd). Keep the existing fixed override distinct from a modifiable base replacement.

- [x] Check mixed permanent and temporary percentages, explicit multipliers, forced and negative overrides, final points, rounding and caps. [Test scaling and publication](../../tests/game_lab_calculations.gd) independently of the original library.
- [x] Inspect sources, suppression and dependencies, compare excluded grants and preview player descriptions without changing the owner. [Check the editor](../../tests/game_lab_calculations_ui.gd).

- [ ] In **Game Data → Calculations → Modifiers**, use the same calculation for equipment, passives and temporary buffs. Start with the resolved base, add and subtract flat points, sum ordinary percentage changes and apply that sum once, apply explicit multipliers, then enforce the stat's limits. Show an inherited base or local item value separately from combat modifiers. Flag conflicting fixed-value effects for review.
- [ ] Walk through 100 base + 20 points − 10 points = 110. A combined +50% gives 165, then ×1.2 gives 198. A maximum of 250 leaves 198 unchanged. Lower it to 180 and show where 18 points were lost. Try changing equipment order and applying the same bonuses through different sources.
- [ ] Add ordinary percentages by default. A weapon trait (+20%), passive (+30%) and blessing (+50%) on 100 damage give 200. Compare multiplying each separately for 234. Reserve explicit multipliers for deliberate scaling such as materials, skills and critical rewards. Show where each factor applies so it counts only once.

| Copies of +20% on 100 | Added percentages | Separate multipliers, rounded |
|---:|---:|---:|
| 1 | 120 | 120 |
| 3 | 160 | 173 |
| 5 | 200 | 249 |
| 10 | 300 | 619 |
| 15 | 400 | 1,541 |

### Automatic grouping by property

Extend the existing stacking calculations beyond ongoing effects to eligible equipment bonuses, permanent modifiers and individual attacks. Use the same rules in Game Lab previews and gameplay. These checks cover planned work.

- [ ] Give each applicable numerical property a default calculation. Let designers set different rules for **Increases** and **Decreases**. Determine direction by how the value changes, even when a decrease benefits the player. Keep existing calculation stages, units and defaults unless explicitly configured.
- [ ] Automatically collect compatible changes to the same property for the same target and action. Require no manually created group. Keep flat points separate from percentages, physical penetration separate from frost penetration and weapon-only bonuses out of unrelated spells.
- [ ] Offer specialised stacking groups only when a subset needs different rules. Keep the ordinary property workflow usable without opening the group editor.
- [ ] Match eligible sources through existing selection rules. Reuse local filters or a saved selection. Check that a newly equipped matching item participates automatically.
- [ ] Assign each eligible change to at most one specialised group. Follow the [existing matching and conflict rules](#configure-groups-in-game-lab). Keep groups independent of one another without nesting.
- [ ] Resolve each specialised group first. Feed its single result into the appropriate property calculation alongside ungrouped changes. Apply final stat limits after the property calculation.
- [ ] Preserve every original source. Count each eligible value once, either directly or through its group. Suppressed values stay available for recalculation. Never include a group result and its original inputs together.
- [ ] Let designers inspect the calculation, see which sources counted or were suppressed and why, and follow the link to the rule responsible.

**Examples for the audit**

- [ ] On movement speed, choose **Add together** for increases and **Remaining percentage** for decreases. Check that +10% and +20% combine to +30%, while slows of 20% and 30% combine to a 44% reduction. Changing the rule for one direction leaves the other rule intact.
- [ ] Use the default **Remaining percentage** rule for armour penetration. Give Erik 40% from Frostbite, 20% from a trait and 10%, 25% and 15% from magical accessories. With no specialised group, expect 72.46%. Use **Strongest wins** for magical accessories alone and expect 64%. Remove the 25% amulet and confirm the 15% bracelet takes over for a total of 59.2%. Check that equipping the same items in reverse order gives the same results.

### Configure groups in Game Lab

The [RPG-166 walkthrough](README.md#stacking-groups-rpg-166) covers the editor, shared calculations, existing continuous effects and isolated publication. Test live status events in [Step 14](#status-stacking-and-reapplication).

Step 12B decision 1, revised. Start with presets and a fixed editor order of **Match → Select → Combine → Limit**. Collapse advanced settings and show active changes. Keep status timers and repeat applications in Step 14.

Step 12B decision 2. Default to **Automatic** matching. When creating a group from an effect, suggest matching rules and preview the affected contributions. Explain why each contribution matches. Allow **Manual** assignment or **Excluded** to opt out. Mark overrides and offer a reset to Automatic.

Step 12B decision 3. Assign at most one primary group per effect. Resolve the stacks of a status before comparing its contribution with others. Prefer the most specific match. For equally specific matches, use optional matching priority under Advanced. Explain the selection and flag unresolved ties. Allow draft saves but block publication until the conflict is resolved. Keep [simultaneous membership](IDEAS.md#simultaneous-membership-in-multiple-stacking-groups) for future exploration.

- [x] Under **Game Data → Mechanics → Stacking groups**, provide reusable definitions such as Cold Slow, Physical Slow and Armour Reduction. Create, duplicate, rename and save custom groups using permanent definition IDs. List affected effects before changing a shared rule. Keep current per-effect behaviour available for ungrouped effects.
- [x] Under **Game Data → Core → Effects**, select a group or create one inline. Show which rules apply to the contribution. Link to the status for its own stack and timer settings when available.
- [x] Show editable settings, individual resets, help and a live comparison. **Apply to draft** updates the draft, **Cancel** discards edits and publishing remains separate.

- [x] While creating a slow or a slow group, suggest **Movement Slows** by default. Keep the settings individually editable. Offer **View stacking rules and compare**. Put the full summary and examples behind an information button. Avoid a mandatory questionnaire.
- [x] Explain when to keep the suggested group and when to create another. Chilled reacting to fire needs a trigger and an effect. Changing its own stack limit belongs on Chilled. Cold slows needing a separate cap or combining independently of physical slows can justify a new group. Keep classification tags independent of the primary stacking group.
- [x] Compare the same example inputs under the existing and proposed rules when using **Create separate group**. Offer **Keep existing group**. For example, Chilled at 30% and Crippled at 40% give 40% when the strongest wins in one group. Separate groups give 58% only if each reduces the remaining speed. Use the actual configured rules where supported. Clearly label illustrative calculations. Leave final movement limits to the stat system.

Step 12B decision 4 moves to [Step 14](#status-stacking-and-reapplication). Repeated applications inherit their defaults from the status.

Step 12B decision 5. Offer **Strongest wins**, **Weakest wins**, **Add together**, **Remaining percentage**, **Boost strongest**, **Reduced additional values**, **Average**, **Newest wins** and **Oldest wins**. Support local and reusable custom formulas, visual editing from a built-in method, reset, automatic worked examples, explanations and side-by-side comparisons.

- [x] Give formulas the strongest, weakest, total, average, count, total excluding the strongest, newest and oldest of the selected contributions. Name what counts in context. For a slow group, show **Different slow statuses** and explain that multiple stacks of one status count once. Three Chilled stacks worth 15% each supply one 45% value. With Frostbound at 40%, a group considering both sees two values. Show the underlying stacks in the explanation.
- [x] For Step 12B, preview Chilled at 15%, 30%, 45% and 30% against a constant 40% Frostbound. **Strongest wins** should show 40%, 40%, 45% and 40%.
- [ ] Repeat with actual applications and expiry in Step 14.

**Shared calculation decision — Option C.** Share the numerical calculation between groups and [individual status stacks](#status-stacking-and-reapplication). Reuse the formula engine, allow independent settings at each level, preserve the original values, generate explanations from the actual calculation and apply the final combined result exactly once. Use example inputs in 12B. Step 14 owns status instances, repeat hits and timers.

**Step 12B decision 6A — Option C.** Reuse [shared selection rules](selection_and_targeting.md) for active values on one target. Count all eligible values by default. Suggest ordering from the calculation method, collapse advanced priorities, allow multiple ordered priorities, break ties consistently, reconsider skipped values when inputs change, explain each inclusion or omission, offer reset to Automatic and hide redundant settings when the calculation already picks a winner. Preserve distinct grant identities. A skipped value stays active for other purposes.

**Step 12B decision 6B — Option C.** Support fixed defaults and gameplay modifiers for suitable numerical settings. Test the number of different statuses that can count, the maximum combined slow and how much of each additional slow applies. Keep changes to the calculation method itself outside this step.

1. Supply fixed base values that work without any modifiers.
2. Default each suitable numerical setting to **Automatic** and show whether it currently accepts modifiers.
3. Let designers choose **Allowed** or **Locked** for each setting and reset it to **Automatic**.
4. Preserve shared settings and original inputs. Calculate effective values separately for each affected target.
5. Recalculate when modifiers change or expire. Check that removing a bonus restores the previous limit.
6. Ignore locked or incompatible changes and explain why. Keep unrelated effects active.
7. Prevent direct and indirect calculation loops, including a result changing its own limit.
8. Enforce technical bounds and any absolute safety limits set by the designer.
9. Reuse shared modifier calculations and inspection. Show the base, sources, changes, limits and result.
10. Collapse advanced settings by default. Keep active overrides and problems visible.

- [x] Preview a 45% slow plus a 40% slow at one quarter strength. Show 55% before the 50% cap. Raise the cap by 15 percentage points for one target and verify 55% there and 50% on a second target. Lock the cap or remove the bonus and verify 50% on both.

**Step 12B decision 6C — Option C.** Resolve settings per target and keep shared definitions intact. Apply personal bonuses to that character’s own values. Require an explicit target modifier for a cooperative change to the group. It affects everyone participating on that target. Follow the existing modifier priorities and safety limits. Explain whose modifier changed the result and why. Check both application orders unless the rule explicitly depends on order. Recalculate when a modifier becomes inactive or expires.

**Step 12B decision 7 — Option A.** Statuses own their durations and handle reapplication and duration changes. Groups have no timer. A suppressed status keeps counting down. Remove expired values from the calculation and immediately reconsider the remaining statuses. Preview these transitions with example values in 12B and exercise real timers in Step 14.

**Step 12B decision 8 — Option A.** Select eligible statuses regardless of origin. Keep available source information for inspection, conditions, triggers and other mechanics. [Step 14](#status-stacking-and-reapplication) handles repeated applications of the same status. Leave per-source group limits out of 12B. Defer [individual stack attribution and per-source group limits](IDEAS.md#stack-ownership-and-source-limits) for future discussion.

- [x] Give Frostbite Chilled at 45% and Numbing Cold at 35%. Give Ice Nova Frostbound at 20%. When the two strongest different slows count, both Frostbite statuses qualify. When Chilled expires, Frostbound takes its place.

- [ ] Apply Frostbite (20% slow), Ice Nova (30%) and Frozen Ground (40%) in Cold Slow. With **Strongest wins**, show 40% and explain why the others are suppressed. Test whether a still-active 30% slow takes over when 40% expires. Apply Crippled from Physical Slow separately and preview the final movement limit after both groups contribute.

**Step 12B decision 9 — Option C.** Suggest compatible presets and existing groups, explain purpose and use, provide worked examples, populate sensible defaults and hide irrelevant settings. Mark changes, allow individual and full resets, update the preview immediately, compare defaults and changes side by side, warn before replacing edits and keep saved settings independent of later preset revisions.

**Step 12B decision 10 — Option C.** Suggest editable examples with add, remove, values, stack counts and temporary toggles. Recalculate immediately. Explain the steps, omissions and limits. Compare saved settings with edits. Reset one example or the whole preview. Use contextual wording and units. Label examples, use the shared calculation, keep sample edits out of definitions and publication, and collapse advanced controls and details initially. Reserve timers and combat simulation for Playtest.

### Game Lab wording audit

RPG-167 reviewed existing editors in place. See the [audit report](wording_audit.md) and [ongoing usability checks](README.md#wording-review). Keep the broader layout redesign separate.

**Decision 1 · Audience.** Write for RPG players with no development experience. Assume familiarity with damage, cooldowns, traits and buffs. Explain concepts such as inheritance, overrides and calculation order through gameplay examples. A player should be able to create Frostbite and predict what changes for Erik without knowing Godot, programming or advanced mathematics.

**Decision 2 · Terminology.** Follow the [shared terminology guide](terminology.md). Keep familiar RPG terms, explain essential Game Lab concepts and replace technical wording with language specific to the task. Use one name per concept across editors.

**Decision 3 · Presentation.** Use concise labels, questions, editable sentences, descriptive checkboxes and optional summaries. Express one relationship per editable sentence.

**Decision 4 · Information.** Use a self-contained setting, quick hint, optional explanation and interactive example as needed. Explain the purpose first. Label invented values, use current inputs where possible and keep previews isolated.

**Decision 5 · Context.** Follow the [eleven principles](README.md#wording-review). Describe what the designer controls and who or what changes. Keep specific configurations and invented numbers in optional examples.

**Decision 6 · Consistency.** Maintain the vocabulary and usability guidelines. Reuse shared explanations and keep editor-specific context. Check new features before completion, automate recurring checks and compare editors at each phase boundary.

- [x] Review the existing editor paths, including settings, summaries, warnings, validation errors and confirmations. Record before and after examples, evidence and remaining issues in the [report](wording_audit.md).
- [x] Keep familiar labels such as **Weight** and **Duration** short. Phrase relationships as sentences with the value and unit in place. Try **Each additional slow applies at [25%] of its normal strength.**
- [x] Review reuse guidance in existing creation paths. Explain what belongs together, what changes elsewhere and how to keep a local edit. Track missing comparison tools in Phase 4.
- [x] Name what counts as one in the stacking editor. Ask **How many different slow statuses in this group can count at once?** Explain that three stacks of Chilled count as one status. In Step 14, give the separate per-status maximum its own label, such as **Chilled can stack up to [3] times**.
- [x] Provide short hints for unfamiliar settings and optional worked examples using the current values where possible. Label invented values. Show that a 20% slow at 25% strength adds **5 percentage points**. Check that the summary explains the outcome, scope and how to reset an override.
- [ ] Have someone try the Frostbite and Ice Nova example without prior discussion. Ask them to predict the result, change a setting, explain the difference and restore the original value. Record misunderstandings and recheck revised text.
- [x] Carry the agreed wording conventions into [AGENTS.md](../../AGENTS.md#game-lab-beta) and the [Game Lab usability guidelines](README.md#game-lab-usability) for future editors.

### Save matching rules as a reusable selection

Step 12B.2 follows the wording audit. Let designers start with local rules and reuse them later without re-entering their work.

- [ ] Offer **Save as reusable selection** in the stacking group editor. Suggest a name from the group. Show which filters can be copied and which checks stay with the group, including stat, direction and units. Explain any differences in what the selection alone matches.
- [ ] Let the designer link the new selection or keep the local rules. Compare matches and competing groups before linking. Preserve the winning group and flag any conflicts. Cancelling leaves the draft unchanged.
- [ ] Try **Cold Slows** with Chilled and Frostbound. Check that Winterborn can reuse the filters independently of group assignment. Verify reset, save, reload and isolated publication. Leave direct collection references for the [Phase 1 and 2 audit](#phase-1-and-2-audit).

## Limits and diminishing returns

**Apply diminishing returns to individual benefits.** Keep the full attribute value available to every calculation that uses it. A warrior with 500 Strength can keep gaining carrying capacity at a steady rate while each additional point contributes less to weapon damage. All thresholds below are examples for playtesting.

### Reusable calculation profiles in Game Lab

- [ ] Under **Game Data → Calculations → Calculation Profiles**, let designers create, duplicate and edit named profiles. Offer Linear, Hard cap, Attribute soft cap, Standard resistance and gentle or aggressive diminishing returns. Later, try a custom curve with draggable points. Store profiles as shared definitions and reference them from individual benefits.
- [ ] In the stat editor, select the input attribute and the benefit it affects. Assign Linear to Strength → Carry capacity and a soft cap to Strength → Damage bonus. Preview Strength at 50, 100 and 500. Check that changing the damage profile leaves the displayed Strength, equipment requirements and carrying capacity unchanged.
- [ ] Show the relevant settings for the selected method. Include units, minimum, maximum, thresholds, benefit per point in each range and the rating needed for half the maximum. Explain that raising the half-effect rating makes the same benefit take more investment. Give each control a default, current value and reset button.
- [ ] Add a test input and graph with input on the horizontal axis and effective benefit on the vertical axis. Show the previous and proposed results and what the next point would add. Display the calculation from source values through stacking, curve and final limits. Warn about invalid ranges or a zero half-effect rating.
- [ ] List every benefit using a shared profile before saving. Let a designer duplicate it to tune one benefit separately. **Save** updates the draft, **Cancel** discards edits and publishing stays separate. Use the same calculation in the preview, Playtest and the host's game simulation.

### Worked comparisons

- [ ] **Linear.** Every additional point grants the same benefit. Try three extra units of carrying capacity per point of Strength. Going from 499 to 500 should still add three.
- [ ] **Hard cap.** Limit fire resistance to 80%. Inputs of 30%, 60%, 80%, 100% and 150% should give 30%, 60%, 80%, 80% and 80%.
- [ ] **Soft cap.** Give full benefit for the first 50 points, half for the next 30 and one quarter for each point above 80. The reduced rate applies only to points in that range. Check 20 → 20, 50 → 50, 60 → 55, 80 → 65, 100 → 70 and 120 → 75. Test just below and above each threshold.
- [ ] **Smooth diminishing returns.** For a nonnegative rating starting at zero, use maximum benefit × rating / (rating + half-effect rating). Set the half-effect rating to 100. Change the maximum from 100% to 90% and compare the columns below. At rating 200 the second profile gives 60%.

| Rating | Maximum 100% | Maximum 90% |
|---:|---:|---:|
| 25 | 20% | 18% |
| 50 | 33.3% | 30% |
| 100 | 50% | 45% |
| 200 | 66.7% | 60% |
| 400 | 80% | 72% |
| 800 | 88.9% | 80% |

### Starting profiles to compare

| Method | Candidates |
|---|---|
| Linear, no extra balance cap initially | Health, mana, stamina, experience gain and carrying capacity |
| Hard cap | Attack speed, armour penetration, cooldown reduction, status chance and stamina cost reduction |
| Soft cap | Damage bonuses from Strength or Dexterity, critical damage and healing effectiveness |
| Soft cap with a final maximum | Movement speed and life steal |
| Smooth diminishing returns | Damage resistance and interrupt resistance |
| Existing damage-dependent calculation | Armour protection already uses Option C. Check that another resistance curve is not applied accidentally. |

### Excess bonuses and exceptions

- [ ] Preview a ring adding 20 percentage points to 75% fire resistance with an 80% cap. Show 95% total, 80% effective, 5 points gained and 15 above the cap. Compare applying a 15-point enemy reduction before the cap (80% remains) and after it (65% remains). Make this order explicit in Game Lab and the player's equipment preview.
- [ ] Try named exceptions through traits or effects. Test Fire Elemental granting immunity, a legendary spear bypassing armour for one skill, Berserker temporarily exceeding normal attack speed and Frozen preventing movement despite a slow limit. Show the source and duration, restore normal rules on expiry and keep engine safety checks active.
- [ ] In Playtest, equip, remove and reapply the same bonuses in different orders. Check that preview and gameplay agree at thresholds, that extra points still benefit other calculations and that clients see the host's result when a temporary exception ends.

## Effects, conditions and statuses

Extend the existing Game Lab resources. A trigger says when to check, conditions decide whether the effect applies and the effect specifies what happens. A modifier changes a value. A status records a state such as Exposed on a particular target. Traits bundle reusable rules and effects. Build the **Interactions** view from those links so designers can find each rule where they need it without maintaining a second copy.

### Damage effects

- [ ] Select the behaviour automatically from where the designer adds damage. Use the same damage types, calculations and defences for both behaviours. Start with a local effect and allow either behaviour to be saved as a reusable effect.
- [ ] **Add damage to an attack.** Create an attack damage effect inside a trait that adds 30 frost. Assign the trait to Frostbite and check the [weapon damage breakdown](#primary-damage-type-and-additional-damage). Verify that the extra damage joins the original hit against the struck target exactly once without another critical roll, durability loss or on-hit trigger.
- [ ] **Deal damage independently.** When adding a standalone damage effect to Ice Nova, select this behaviour automatically. Deal 100 frost damage once to each enemy selected by the skill before resistance. Verify that casting the spell while holding Frostbite neither requires a weapon hit nor automatically adds the axe’s 30 frost damage.

### Cooperative event triggers

- [ ] In the Trigger editor, let a designer choose the event, who performed it and who received it. Offer supported relationships relative to the character who owns the trigger. Distinguish **Another player in the party** from **Any ally** so a designer can exclude the owner and allied NPCs.
- [ ] On Erik's trait, create **When another player in Erik's party applies Frozen to an enemy**. Preview the event with Freja casting Ice Nova on Gruk. Label Erik as the trait owner, Freja as the player who applied Frozen and Gruk as the affected enemy. Show the skill when the event supplies it.
- [ ] Pass the participants to the [condition editor](#10-choose-who-or-what-to-check). Add **The affected enemy is within 10 metres of Erik**. Keep the event filter on the trigger, the distance check in its condition and the reward on the effect.
- [ ] In Playtest, verify that one successful application by Freja in range grants Erik the reward once. Try Erik's own cast, an allied NPC, a player outside the party, a resisted application and an enemy out of range. Explain which event filter or condition prevented each reward.
- [ ] Verify that hitting an already Frozen enemy with Frostbite can satisfy **The target is Frozen** without firing another application event. Use the participants supplied at the time of the event. Keep historical status attribution separate.

### Step 13 status and stack events

- [ ] Offer separate triggers for a successful application, a stack added, **Reaches maximum stacks**, **Applied while already at maximum stacks**, a stack removed, a stack expiring and the status ending. Explain the difference between reaching the cap and applying again while full. Show which events happen before a change and which report a completed change.
- [ ] Expose the target, incoming character and source when available, previous count, incoming stack count, effective maximum and reason for removal or expiry. Supply the actual new count after resolution. For a pending application show the proposed change. Keep the event independent of any future history of who applied each stack.
- [ ] Allow a valid incoming application to be prevented or replaced by a supported reaction. Resolve immunity and failed applications before the at-cap reaction. Guard against immediate and indirect reaction loops. Ensure a cancelled application never reports a successful stack gain.
- [ ] Author **Shattering Ice** on Erik. When he applies Chilled to an already full target, deal 50 frost damage per existing stack, consume the stacks and prevent the incoming stack. Read the count before consumption. Link this rule to the [Step 14 lifecycle checks](#status-stacking-and-reapplication).

### Authoring in Game Data

- [ ] In **Conditions**, keep numerical comparisons and add checks for a named status or tag, equipment, damage type, skill category, position, distance, animation phase, hit location, source or ally, environment, previous action and structural damage. Pick whose value to inspect. Support **All**, **Any** and **Not**. Try “behind the target AND (Exposed OR Guard Broken) AND NOT immune to critical hits”.
- [ ] Try creating a local condition inside the effect editor, such as health below 30%. When several skills use the same effect, check that they follow the condition on that effect. Show the source and affected definitions before saving a shared change.
- [ ] In **Effects**, show only fields relevant to each selected result. Support stat changes, temporary modifiers, applying, removing, consuming, transforming or extending a status, changing the incoming hit, guaranteeing a critical, triggering a reaction, granting a temporary skill and triggering another effect. Let one activation have several results. Preview chance, cooldown, duration, interval and stacking behaviour.
- [ ] In **Statuses**, edit name, description, category, tags, icon, duration, stacks, effects, modifiers, immunity, removal and dispel rules. Add animation, visual and sound cues and visibility by audience. Store remaining time, stacks, source and target per active instance. Applying a status to one enemy must leave other enemies and the shared definition unchanged.
- [ ] In the status editor's **Interactions** view, group incoming references by what applies, exploits, changes or removes the status. Include rules that match through a tag. For Exposed, follow links to Crushing Blow or Concussive, Backstab or Piercing Shot, and Cleanse or Defensive Recovery. Let designers open the linked effect directly.

### Timing and worked examples

- [ ] In Playtest, step from attack start through confirmed contact, before dealing or receiving damage, damage calculation, damage applied, after-hit effects, reactions and death rewards. Resolve critical bonuses before calculating the hit. Log status application, active ticks, refresh, consumption, removal and natural expiry separately.
- [ ] Recheck the Ring of Endurance's 10 stamina on parry, timed Burning ticks, stack limits and expiry. Compare Crushing Blow granting four seconds of Exposed with the mace's minimum impact of 25 and 5–50% chance from structural damage. Before damage, a Backstab from behind against Exposed guarantees 200% damage and spends one opening. A miss or frontal hit should leave it available.
- [ ] Create **Conductivity** once. Before receiving damage, check for Wet and incoming lightning. Try 100% activation, +50% lightning damage and +25 percentage points of stun chance. Keep Wet active. Test minimum lightning damage of 10 and a two-second cooldown. Compare Soaked, Drenched, Submerged and Rain Exposure. Applying two Wet sources must not double the same bonus.
- [ ] Test buildup and transformations. Try Chilled → Frostbitten → Frozen, then Shatter on heavy impact. Compare Bleeding → Heavy Bleeding → Blood Loss → Unconscious. Vary stack count, magnitude, elapsed time or a qualifying follow-up. Preview each stage's feedback, recovery and removal.
- [ ] Compare Off Balance + Shield Bash for knockdown, Rooted + charge for impact, and Guard Broken + Heavy Attack for structural damage. Try Bleeding reducing healing, a bandage removing Bleeding, an antidote removing Poisoned, Courage suppressing Fear, Rally restoring stamina and fire immunity preventing Burning. Check whether a suppressed status remains after the suppressing effect expires.

## Environmental interactions and surface types

- [ ] Use the same triggers, conditions, tags, effects and statuses for characters, equipment, doors, breakable objects, traps, weather and terrain. In **Game Data → Surface Types**, create Water, Ice, Mud, Oil, Grass and Stone. Edit movement, friction, footsteps, traits, effects, statuses and feedback. Keep the surface definition reusable across areas.
- [ ] Add effect targets for self, attacker, struck entity, surface, current occupants, nearby entities, connected surfaces and an area. Preview the selected region, affected occupants and propagation boundary in the shared Playtest environment.

### Electrified pool trial

- [ ] Choose Water as the surface type and use Wet and Liquid as shared classifications. Give the pool a Conductive Surface trait and an effect that extinguishes Burning. When lightning hits the water, apply Electrified to that pool for four seconds. Every 0.5 seconds, damage occupants and roll for stun. Show sparks on the affected area and play a sound while the danger lasts.
- [ ] Test an empty pool, a character already inside and one who enters halfway through. Leave before the next tick, re-enter and compare with standing on the bank. Verify one application per eligible occupant per tick, no hits after expiry and no duplicated timer on re-entry. Recast lightning and check the chosen stacking rule.
- [ ] Stage a Guardian pushing enemies into the pool, a Mage electrifying it, a Ranger keeping enemies inside and a Rogue exploiting the resulting opening. Repeat against players. Compare friendly-fire settings, cues without sound and credit for setup, displacement and damage.
- [ ] Use a single area and timer for a puddle. Split a river or lake into regions. Strike near a boundary and check that only explicitly connected regions within the configured range react. Test movement across overlapping areas and confirm the same occupant never takes a duplicate hit from one pulse.

### Other environmental tests

| Setup | Result to try |
|---|---|
| Rain → puddle → frost → fire → lightning | Freeze a crossing, melt it into water and steam, then electrify the water. Check footing and occupants at each change. |
| Burning + water or rain | Extinguish fire. Compare steam, wet ground and the end of burning ticks. |
| Ice + heavy impact | Crack or break the surface. Check what happens to anyone standing on it. |
| Oil + fire or frost | Ignite or explode with fire. Try a thick slowing surface with frost. |
| Poison cloud + fire | Only combustible poison types explode. |
| Dry grass + fire + wind | Spread fire downwind. Check that rain and nonflammable terrain stop propagation. |
| Wooden door, metal fence, frozen lock, cursed chest | Test ignition, conduction, brittleness and a triggered curse through the same effect editor. |

- [ ] Give the host responsibility for resolving interactions. Define priority for simultaneous fire and frost, prevent circular trigger chains and log why propagation stops. Use a repeatable seed, pause and step through the event history. Show the source, target, matched conditions, roll, changes, expiry and credit.
- [ ] Repeat on two clients with latency and packet loss. Compare surface state, status lifetimes, damage, control changes and one-use opening consumption. Measure host physics time and network traffic while increasing active regions and occupants. Compare the preview with published gameplay before marking these tests complete.

## Properties, stats and modifier targeting

**Each entity type supplies its required stats.** Designers can add compatible optional stats when an item, skill or other definition needs them. Use a stat for any numerical property that gameplay modifiers should be able to change. Editing a number in Game Lab alone does not make it a stat.

### Where a value belongs

| Kind | Purpose | Examples |
|---|---|---|
| Property | Describe or configure a definition | Display name, material link, 3D model, animation clip, fixed level requirement |
| Stat | Give a numerical property units, limits and rules for modifiers | Weight, base damage, Strength, gold value, attack speed, duration, maximum stacks |
| Calculated value | Show a result derived from other inputs | Reach measured from the animation, impact from mass and contact speed |
| Runtime state | Track what is happening to one particular item, character or status | Current health, current sharpness, stacks remaining, time left on Exposed |

- [ ] Show calculated values with their inputs. If a designer needs modifiers on a result, expose it as a derived stat with a calculation profile. Check that the calculation applies each bonus once. Keep current values on the instance. For example, Maximum Sharpness can change through modifiers while sharpening one axe changes only its own current sharpness.
- [ ] Keep responsibilities visible in the editor. A trait bundles reusable capabilities, rules, modifiers and effects. A modifier changes a stat. A trigger and conditions decide when an effect acts. A status holds an ongoing state. Tags classify the sources and targets. Stacking groups choose which contributions count and calculation profiles determine the resulting benefit.

### Required and optional stats in Game Data

RPG-154 adds the [Stats tab and Stat rules](README.md#stats-on-weapons-characters-and-skills-rpg-154). The tab exposes required weapon, skill and effect values alongside optional and granted stats. See the [Frostbite example](../../docs/screenshots/game-lab-stats.png). The grouped editors, calculation profiles and status examples below still have follow-up work.

- [ ] Start each editor with the required stats in their property groups. Show the effective value and its source. For a Great Axe, include Weight and Base Damage automatically. Accept valid inherited values. Flag any missing required value in its group and prevent removing a required stat from an individual weapon.
- [ ] Use **Add stat** to offer compatible optional stats, excluding duplicates. Try adding Spell Power to an enchanted axe. Keep the ordinary axe unchanged. Show Maximum Sharpness through Sharpenable and avoid adding a second copy manually. Explain which game rule uses an optional stat or flag that it currently has no gameplay effect.
- [ ] In **Game Data → Core → Stats**, edit name, description, category, unit, default, minimum, maximum, calculation profile, supported entity types and permissions for modifiers, inheritance and local overrides. Try **Duration** under Timing, measured in seconds, default 4, range 0–600, Linear, available to skills, effects, statuses and traits.
- [ ] Reuse the same Duration definition for Burning, Poisoned, Bleeding, Frozen and Exposed. Give Burning six seconds and Exposed four seconds. Editing Burning must leave Exposed unchanged. An effect applying a status uses its default duration unless it explicitly changes that application. Show the resolved duration before starting the timer.

| Editor | Other stat examples |
|---|---|
| Character | Strength, Dexterity, maximum health and stamina, movement speed, interrupt resistance |
| Equipment | Weight, base damage, protection, gold value |
| Skill | Damage multiplier, stamina and mana costs, cooldown |
| Effect or status | Activation chance, magnitude, tick interval, damage per tick and the maximum stacks set on the status |
| Trait | Maximum sharpness, loss per hit, flat or percentage penetration |
| Surface | Friction, conductivity, flammability, movement restriction |

### Target a modifier and verify its scope

RPG-156 completes [one-attack targeting](README.md#target-one-attack-rpg-156) and [shared outstanding work](README.md#outstanding-work) on the beta branch. Exact definitions and slots, inherited selections, grouped tags, exclusions and independent grants use the same matcher in preview and supported runtime paths. Compare the [editor preview](../../docs/screenshots/game-lab-modifiers.png) with the combined attack in Stats. The broader examples below still depend on later gameplay resources and calculation steps.

- [ ] In **Game Data → Modifiers**, select target category, compatible stat, operation, amount and scope. Offer all compatible targets, matching tags or specific definitions. Distinguish outgoing effects applied by the owner from incoming effects received by the owner. Show matching examples and warn when nothing matches.
- [ ] Try **Statuses → Duration → Increase by 25% → Bleeding tag → Applied by owner**. A four-second bleed inflicted by the owner lasts five seconds. Verify incoming bleeds, an ally's independently applied bleed and Burning remain unchanged. Keep shared definitions and other active instances intact.
- [ ] Compare outgoing fire damage, damage with two-handed weapons, defensive skill stamina costs, outgoing beneficial durations, incoming harmful durations, one named skill and one specific weapon. Show why each modifier matched or was skipped. If the same modifier matches through both a tag and an explicit selection, count that grant once.
- [ ] Preview the proposed two-stage duration calculation for Exposed. Four seconds × 1.50 from the warrior's Opening Maker × 0.75 from the knight's Composure gives 4.5 seconds. Sum ordinary percentages within each stage. Compare with putting both in one additive group, which gives five seconds. Show the difference in Game Lab before choosing the rule.
- [ ] Trace a Steel Great Axe from the Base Damage stat's default of 10 to the Great Axe type's 80. Steel at ×1.2 gives 96. Axe Mastery adds 15% for an effective 110.4 before skill scaling and armour. Unequip the passive to return to 96. Override the type value on one axe, then **Restore base** and verify other axes never changed.

## Configurable trait parameters and inheritance

**Inherited modifiers and traits are read-only on the receiving entity.** Follow the [ownership rule](README.md#inherited-modifiers-and-traits) in every editor. The parameter examples below apply only where a trait is assigned directly. A child inheriting that assignment cannot change its settings.

### Create a trait in Game Data

- [ ] In **Game Data → Traits**, set the name, description and compatible entity types. Use the existing property groups to add stats, modifiers, effects, rules, granted skills, conditions and tags as needed. For example, Sharpenable applies to weapons and weapon types. Hide it from the armour and character pickers.
- [ ] Under **Parameters**, let the designer select a numeric value from the trait or one of its components and enable **Allow local override**. Preview the item editor. Show a friendly label, explanation, units, limits and default from the original field. Keep unexposed settings under the trait designer's control.
- [ ] Link each parameter to one existing field. For example, expose the activation chance on the trait's Expose effect. Editing it on a mace changes that application only. Check that the game makes one chance roll and leaves other uses of Expose unchanged. Use the duration of Exposed by default unless the effect specifies a duration for that application.
- [ ] Keep traits independent in the first version. Later, try a **Vampiric Weapon** preset that assigns Life Steal, Blood Affinity, Cursed and Sunlight Weakness together. Each assignment remains visible and editable separately.

### Assign a trait and override individual settings

- [ ] In the item or type editor, choose **Add trait** and expand the directly assigned trait. Show only the exposed controls. Label each **Default**, **Inherited from…** or **Local**. Provide **Reset** per parameter, **View trait definition**, **Save** and **Cancel**. Warn before changing a shared definition and list affected users.
- [ ] Store exposed settings only on the owner that made the assignment. Reset one local parameter to its shared default without changing the others. On a child, display the resulting values read-only. Apply live character and status modifiers after resolving the definition, type and item values.
- [ ] Assign Sharpenable to Great Axe with maximum sharpness 100, a 20% bonus and loss of 0.5 points per hit. For a unique axe, disable that inherited trait and add Greater Sharpenable separately. Change the type’s bonus to 25%. Re-enable Sharpenable and verify it uses 25%. Check compatibility with Greater Sharpenable without removing it.
- [ ] Give the Armour Piercing trait a shared default of 0 flat points and 10% penetration. Set an Iron War Pick to 15% and a Mithril War Pick to 25% using the same trait. Edit the shared flat value and check that it reaches both picks without changing either percentage.

### One Concussive trait on three weapons

Concussive combines a stagger modifier and an Expose effect. Expose the five settings below and keep the requirement for physical contact fixed. The following values are examples for Playtest.

| Exposed parameter | Wooden club | Iron mace | Earthbreaker |
|---|---:|---:|---:|
| Stagger bonus | 15% | 50% | 80% |
| Minimum impact | 15 | 25 | 30 |
| Base activation chance | 3% | 5% | 15% |
| Maximum activation chance | 25% | 50% | 75% |
| Exposed duration | 2 s | 4 s | 6 s |

- [ ] Test stagger inheritance separately. Set the Concussive default to 30% and assign it to Mace at 50%. Disable it on one mace. Change the type value to 80%, save and reopen. Re-enable Concussive on the mace and verify 80%. Reset the type to 30% and verify the mace follows.
- [ ] In Playtest, use the same target, structural damage and random seed for each weapon. Test below and above the impact thresholds. Inspect the active modifier, chance, result and duration. Verify that changing one weapon's parameters never adds a second copy of the trait or changes another weapon.
- [ ] Try numeric overrides with Flammable (ignition chance and duration), Conductive (lightning susceptibility and radius), Poisonous (magnitude and chance), Reinforced (structural damage reduction), Regenerating (amount, interval and delay), Coatable (duration), Self-Illuminating (light intensity and radius) and Water Breathing (duration and stamina cost). Verify that poison type, allowed coatings, light colour and the effects, triggers and removal rules of Cursed stay in the trait definition.

## Direct item bonuses, modifiers and effects in the editor

### RPG-171 modifier redesign

- [x] Share [manual groups](README.md#manage-manual-groups) across selection and targeting. Check manual membership from either side, one member type, multiple memberships, no nesting, references, deletion protection and isolated release.
- [x] Test weapon, wielder, skill and effect choices. Check any and all, exclusion priority, changing membership, once per grant, source scope, direction, matching and inactive feedback.
- [x] Check [compact actions and settings](README.md#review-a-change-before-confirming), inherited restrictions, local resets, calculation order, capped stacking, priority classification and changes that need confirmation.
- [x] Check both range endpoints, the opening baseline, indirect bonuses, mathematical steps, read-only inspection, temporary inputs and preservation of legacy recipients.
- [x] Run the [weapon](../../tests/game_lab_weapon_design.gd), [targeting](../../tests/game_lab_targets_ui.gd) and [publication](../../tests/game_lab_modifiers.gd) examples alongside the regression suites. Preserve the editable and released game data.
- [ ] At each remaining editor review, apply the [designer-control check](#designer-control) and adopt the shared controls where appropriate.
- [ ] During Playtest integration, verify a weapon modifying a separately learned skill and incoming healing when actual equipment and event context are available. Review gameplay override priority separately.

Let designers finish common tasks inside the item or skill editor. A direct bonus is a local modifier. Use the same calculations, targeting and stacking rules for all grants.

### RPG-205 modifier workflows

Use the [workflow test](../../tests/game_lab_modifier_workflow.gd), [weapon walkthrough](../../tests/game_lab_weapon_design.gd), [targeting checks](../../tests/game_lab_targets_ui.gd) and [calculation checks](../../tests/game_lab_modifiers.gd). Use isolated drafts and release paths.

- [x] 1–3. Add physical points, then 4–10 frost and 50% increased frost. Check both endpoints and the indirect bonus.
- [x] 4–7. Use temporary Intelligence to scale frost damage, compare conversion with gain and add five Strength to the wielder. Verify that example inputs never reach the saved owner.
- [x] 8–10. Target manual skill groups, apply a compatible stacking rule and choose the order from the comparison. Verify reset and the original baseline.
- [x] 11–14. Disable an inherited grant alongside an independent local one, disable a prerequisite, inspect trait sources, duplicate, edit, remove and undo. Check that undo preserves intervening edits.
- [x] 15–18. Reopen saved disabled entries, cancel a draft, inspect inactive and invalid changes, and compare Modifiers, Stats and Damage. Verify release isolation.
- [x] **Editor complete.** Review search, explanations, method switching, the four grouping choices, formula creation, clean shutdown and rendered layouts.
- [ ] **Gameplay integration complete.** Verify separately learned skills and incoming effects with real equipment and events, friendly and hostile conversion with multiplayer consent, and activation groups once traits support them. Retain the override priority review.

### Modifier editor acceptance checks

- [x] Record [the 17 modifier decisions](modifier_editor_scope.md). See the [isolated calculation and release checks](../../tests/game_lab_modifiers.gd) and [weapon walkthrough](../../tests/game_lab_weapon_design.gd).
- [x] Verify the [clean start inventory](modifier_editor_scope.md#clean-start-inventory) against the working library and seeds. Remove the three starter modifiers and their four assignments. Check 109 remaining editable definitions from the original 112, no broken references and no standalone modifier category. Verify Gruk’s updated baseline. Recreate needed test cases in isolated fixtures. Preserve unrelated work, old backups and published data.
- [x] Start with zero saved modifiers. Add a compatible Corruption resistance stat and verify the owner’s property picker offers it without a new modifier definition. Test point increases, percentage points, relative percentages, bounds, locked controls and incompatible targets.
- [x] Try fixed, ranged, scaled and formula inputs. Roll two 4–10 ranges independently. Check 8–20 in the preview. With 20 base Strength, 30 persistent and 36 current, a factor of 0.5 adds 10, 15 or 18. Verify a circular calculation explains the cycle and blocks publication. Save an incomplete draft safely.
- [x] [Search by property or choose an operation first](README.md#add-frost-damage-to-the-iron-great-axe). Combine search with category, operation and availability. Show compatible choices, remove a single filter, clear all, and carry the selected operation into the editor.
- [x] Add 4–10 points of each individual damage type directly. Verify 80 slashing plus 4–10 frost and +50% frost gives 86–95 in Stats and Damage. Remove the flat points and verify the percentage becomes inactive. Check independent duplicates, missing subtraction, direct conversion and gain, and prevention of chained transfers.
- [x] Test an inactive frost percentage modifier before, during and after a trait supplies frost damage. Explain the missing property. Permit publication of an otherwise valid inactive modifier. Keep activation separate from selections. Verify specific, all-compatible and selected targets. Test automatic stacking, an explicit group where supported, suppressed values and independent duplicates.
- [x] Verify [damage origin](#verify-damage-origin) and percentage limits. On 80 slashing, requests of 50%, 50% and 25% become 40%, 40% and 20%, producing 32, 32 and 16 points. Remove the third source and verify the original two shares return to 50%. Reject a friendly conversion by default while retaining independent benefits.
- [ ] Verify consent and hostile rules with their gameplay consumers. The calculation accepts an explicit decision. The multiplayer consent interface remains open.
- [x] Inspect the source groups, collapsed counts and warnings. Check immediate property search, a suggested name without an amount, custom naming, field guide, inline and expanded editing, duplicate, remove and [whole-entry inheritance](#inherit-individual-entries). Test an edit from 10% to 15% to 20%. Both comparisons must use 10% until Confirm. Cancel must leave the baseline intact. Reopen after saving and compare Stats and Damage.
- [ ] Once traits support activation, test a trait-wide requirement and multiple matching groups. Show simultaneous matches. Verify that only active groups contribute and explicit exclusions work. Confirm the timing and value source in Playtest when supported.

### Verify conditional bonuses

- [x] Record [which system owns a conditional bonus](README.md#conditional-bonuses). Modifiers describe numerical changes. Traits grant capabilities and control passive activation. Triggers identify events, effects perform actions and statuses own ongoing changes.
- [x] Check that new modifiers and their assignments have no activation condition.
- [ ] Recreate the low-health example as an isolated trait test once trait activation is available.
- [ ] Give Cold Blooded an optional activation condition. Check Erik’s 80 damage against an ordinary target and 96 against a Chilled one. With no condition, the trait stays active while granted. Confirm a direct bonus follows its source without a separate activation condition.
- [ ] In Steps 13 and 14, verify a qualifying hit restores 10 stamina once. Separately test a hit that grants Frost Fury for five seconds. Let Chilled expire first and confirm Erik keeps the bonus until Frost Fury expires.
- [x] Verify Frozen Edge grants 4–10 frost damage and +50% frost damage produces 6–15. Remove the last frost source. The percentage must stay inactive until a source provides frost damage again. Use shared range handling for traits and modifiers.

### Choose where to edit

| What the designer wants | Where to make the change |
|---|---|
| Reduce one Iron Great Axe from 5 kg to 4 kg or raise its base damage from 80 to 90 | Override that property on the axe. Show the final value and **Restore base**. |
| Increase damage only for this axe's Heavy Attack | Override that skill's damage setting on the axe. |
| Give the wielder 10 Strength or improve all their fire damage | Add a character bonus under **Bonuses & Modifiers**. |
| Grant several weapons +15% damage against demons | Assign a reusable trait with **Target is a demon** as its activation condition and a +15% damage modifier. |
| Give a sword a chance to ignite enemies | Use [Weapons → Effects](#adding-effects-to-a-weapon) to assign a trait that triggers Ignite. |
| Reuse a package of rules, modifiers and effects | Assign a trait such as Vampiric Weapon. |

### Add a bonus without leaving the item

- [ ] In weapon and armour editors, offer **+ Add modifier** and open property search. List each bonus with its source and a plain-language summary. Try +10 Strength, +15 percentage points of fire resistance and +50 maximum health.
- [ ] Choose **Character → Attributes → Strength → Increase by value → 10**. Show a preview of 25 → 35. **Add** puts the local bonus in the current draft. **Cancel** returns to the editor with the previous inputs intact. A local bonus needs no separate name.
- [ ] Offer increase or decrease by value or percentage. For percentage stats, distinguish percentage points from relative changes. Starting at 20% fire resistance, +10 percentage points gives 30% and a 10% relative increase gives 22%. Show the calculation before saving. Keep Multiply, Set fixed value, Set minimum and Set maximum under **More operations**.
- [ ] Use automatic activation defaults. Character bonuses apply while the source item is equipped, including when sheathed. Weapon bonuses apply when using that weapon. Skill bonuses apply when using that skill. Show a short summary instead of another mandatory dropdown.
- [ ] Keep restrictions with the target and stacking rules under **Calculation settings**. For +10 Strength below 30% health, put the health check on a trait granted by the equipped Great Axe. Compare a sheathed sword granting +10 Strength with a bonus of +20% slashing damage restricted to strikes from that sword. Test a bow swap, an item in the backpack and a strike from the other hand.
- [ ] Preview more targets such as equipped armour, all skill costs, Shield Bash impact, heavy attacks, outgoing Bleeding duration, incoming poison duration and nearby allies. For an aura, show how allies enter and leave its range.

### Add an effect and choose its trigger

- [ ] Offer **Add effect** and **Link reusable effect** in trait, skill and other supported item editors. On weapons, [choose a trait first](#adding-effects-to-a-weapon). In a flaming sword's trait, choose **On successful hit → Apply status → Burning → 25% chance**. Default to the struck enemy and show Burning's inherited settings. Confirm a miss makes no roll and a qualifying hit rolls once. Use a repeatable seed to inspect both successful and failed applications.
- [ ] Select an existing trigger in place. Where a new trigger is needed, let designers name it, choose a supported event and return to the same draft. Explain when the event fires. A new trigger label alone cannot create a new gameplay event.
- [ ] Compare an immediate effect, a status application and a change to the current hit. Restore 10 stamina on a successful parry, have Ignite apply Burning after contact and evaluate Backstab against Exposed before damage. Show only the relevant controls. Allow inline conditions under **Advanced**.
- [ ] Offer **Save as reusable effect**. Name the shared definition, return to the same editor and replace the local copy with a link. Keep the effect's local condition with it. Check that the effect still applies once. Preview affected uses before editing a shared definition.

### Inherit individual entries

- [x] Adopt the [ownership rule for inherited modifiers and traits](README.md#inherited-modifiers-and-traits). Keep ordinary property overrides separate.
- [ ] In Modifiers, Traits, Stats, Damage and Effects, show the granting source. Offer **Disable** and **Re-enable** for a whole inherited entry. Keep disabled entries collapsed with a count. Omit **Replace**, numeric overrides and switches for individual components inside a trait. Edit or remove an independent local modifier. Remove a directly assigned trait without changing its definition.
- [ ] Try a Frost Dagger type granting +20% frost damage and a unique dagger adding +15% locally. With additive stacking, verify +35% together and +15% after disabling the inherited modifier. Rebalance the type to +10%, save and reopen. Re-enable it and verify +25% with the local +15% intact.
- [ ] Repeat with Frozen Edge inherited and Greater Frozen Edge added locally. Disable Frozen Edge, change it at its source, then re-enable it. Keep Greater Frozen Edge intact. Apply both when compatible. Explain conflicts and let the designer choose which to keep active. Verify a separate grant from a material survives disabling the type grant.
- [ ] Before retiring the beta’s inherited override and replacement controls, review saved overrides and verify migration preserves effective values, source identities and independent local additions.
- [ ] Give Great Axe +5 Strength, its material +10 percentage points of fire resistance and one Iron Great Axe +15 maximum stamina locally. Disable the inherited Strength bonus on that axe, add a new bonus to the type and confirm the new bonus still arrives. Restore Strength and verify the current inherited value returns. Check that other axes never receive the local stamina bonus.
- [ ] Save and reopen the item. In Character and Playtest, equip, sheathe, switch and unequip it. Show which modifiers are active, which conditions failed and where each triggered effect came from. Confirm removing the item removes its equipment bonuses while an existing status follows its own expiry rules.

## Status editor and control restrictions

### Status stacking and reapplication

Step 14 owns the rules for repeated applications of the same status on one target. The [stacking group](#configure-groups-in-game-lab) receives the resulting value for each affected stat.

- [ ] Emit the [Step 13 events](#step-13-status-and-stack-events) from the status system. Compare the count before a valid application with the target's current effective maximum. Fire the at-cap reaction once before ordinary refresh, replacement or overflow. Keep removal, expiration and consumption reasons distinct. Group suppression alone never removes a stack.
- [ ] Test **Shattering Ice** on one target while a second stays unchanged. With a maximum of three, the third application reaches the maximum. The fourth deals 150 damage and leaves zero stacks. With a trait raising the maximum to five, the sixth deals 250 and leaves zero. Check immunity, multi-stack applications, removal, independent expiration and a reaction attempting to reapply itself.
- [ ] Under **Duration & Stacking**, configure whether the status stacks, its stack limit, behaviour when full, duration, expiry, stack count display and how stacks determine strength. Allow a formula for the strength of the status. Show relevant settings only.
- [ ] Keep all six reapplication behaviours from decision 4. Inherit the status defaults, mark local changes to exposed settings and offer **Restore inherited**. Decide how to handle repeats by the same attacker and by different attackers, independent timers, overflow and any dynamic stack limits here.
- [ ] Apply Erik’s Chilled from Frostbite three times at 15% per stack while Ice Nova’s Frostbound remains at 40%. Verify that suppressed statuses still gain stacks and their timers keep running. At 45%, Chilled wins. After one stack expires, Frostbound wins again. Other effects of either status remain active.
- [ ] Preserve the existing behaviour of saved effects, including **Unique** and **Keep strongest**, when connecting the status editor to earlier definitions.

| Reapplication | What happens when applied again | Example |
|---|---|---|
| Refresh | Restart the timer without adding a stack | Exposed |
| Extend | Add time to the remaining duration | Burning |
| Stack | Add a stack subject to the status limit | Bleeding |
| Ignore | Leave the active status unchanged | Temporary immunity |
| Replace | Remove the previous application and use the incoming one | Weapon enchantment |
| Independent | Track each application and its expiry separately | Poison |

### Cooperative stacking trials

- [ ] In **Playtest**, have four warriors each apply 25% Armour Fractured to the same chest piece with 200 protection. Compare how the status combines four applications with no group limit. Apply personal penetration after the shared reduction.

| Reduction rule | Protection remaining |
|---|---:|
| Add all four reductions | 0 |
| Multiply the remaining protection by 0.75 four times | 63.28 |
| Keep only the strongest | 150 |
| Add reductions up to 50% | 100 |

- [ ] If [per-attacker tracking](IDEAS.md#stack-ownership-and-source-limits) is adopted later, set Armour Fractured to three stacks with one per attacker, a visible count and refresh on repeat hits by that attacker. At 25% per stack, the status supplies 75% for three allies. Cap the Armour Reduction group at 60% to leave 80 protection. Repeated hits from one warrior alone should leave 150.
- [ ] In the event history, show available source information, active count, time remaining, ignored or replaced applications and the amount lost to the cap. Test simultaneous hits, expiry, reapplication and different body parts. Check that the host and both clients agree. Compare identical modifiers from gear and temporary effects and verify the stat returns to its original value after they expire or are removed.

### Shared statuses and application settings

- [ ] In **Game Data → Statuses**, group fields under General, Stats, Duration & Stacking, Modifiers, Effects, Removal, Immunities, Feedback, Tags, Interactions and References. Show Control Restrictions when a status limits movement or actions. Classify statuses as beneficial (Blessed), harmful (Burning) or neutral (Wet). Use tags such as Fire, Heat and Damage over Time for interactions.
- [ ] In the effect editor, let **Apply status → Create status** open the same editor and return to the draft with the new shared status selected. The effect decides when and how often to apply it. The status owns its default behaviour. Let its designer expose selected parameters for individual applications.
- [ ] For Burning, expose duration, damage per tick, interval and spread chance. Try defaults of six seconds, 10 damage per tick, one second between ticks and 10% spread chance. Keep the three-stack limit and extinguishing rules shared. Compare Flaming Sword (3 s, 5 damage per tick), Fireball (6 s, 15), burning ground (4 s, 8) and dragon breath (10 s, 30). Water should extinguish all four.
- [ ] In Playtest, apply the sword first and dragon breath second, then reverse them. Compare replacement, independent timers, strongest active source with the weaker one resuming for its remaining time, and combining intensity up to a cap. Log which source supplies each tick and when each expires. Configure how these applications interact on the shared Burning status.
- [ ] Show only relevant stats. Try Poisoned with healing reduction, Exposed with exploitation charges, Frozen with a break threshold, Electrified with radius and stun chance, Bleeding with a movement damage multiplier and Fractured Armour with protection reduction and an affected body part.
- [ ] Support timed, consumed, cleansed, source-dependent, area-dependent, threshold-based and permanent statuses. Try Exposed ending after four seconds or the first qualifying exploit, a curse ending on cleansing, Wet ending on leaving water, an aura ending on unequip and a permanent injury. Every control restriction must still have a finite release time.
- [ ] Preview the lifecycle. Play ignition audio on application, deal damage on ticks, reduce healing while active, intensify flames as stacks increase and transform at maximum stacks. Try stamina on consumption, sound on removal and immunity on natural expiry. Verify each ending pays its rewards once.

### Guarantee a return to player control

- [ ] Let designers restrict movement, attacking, blocking, dodging, item use and special abilities individually. Keep camera movement and menus available by default. Display which actions remain usable, how to escape and how long the restriction can last.
- [ ] Require a positive maximum duration for every loss of control. Show the default, current setting, units, reset and an explanation. Reject missing or unlimited release times when publishing. End the restriction at the earliest valid release, even if a separate ongoing effect persists.
- [ ] Let the designer choose early removal on source death, disappearance, interruption of a channel, leaving an area or combat ending. Release a grab if its source disappears. Compare Frozen persisting briefly with immediate thaw on caster death. Burning and poison can continue independently of the caster.

| Restriction | Example early release or normal ending | Trial maximum |
|---|---|---:|
| Frozen | Heat or sufficient impact breaks the ice | 6 s |
| Stunned | Timer expires | 3 s |
| Rooted | Escape skill or roots destroyed | 8 s |
| Petrified | Ally cleanses the target | 10 s |
| Fear | Leave the source's influence | 5 s |
| Knockdown | Get-up animation completes | 4 s |
| Grabbed | Attacker releases, is interrupted or disappears | 5 s |

### Diminishing returns and recovery

- [ ] Assign related restrictions such as Frozen, Stunned and Petrified to a shared **Hard control** group. Track consecutive applications per affected character across all casters. Under **Game Data → Calculations**, expose the duration steps, recovery window, group maximum for uninterrupted control and immunity after release. Show these settings from the status editor.
- [ ] Test 100%, 50%, 25% and then immunity. For separate six-second freezes within the same diminishing returns window, expect 6 s, 3 s, 1.5 s and then no freeze. Wait out any brief release immunity between attempts. Restore the first duration after the configured recovery window. Keep this reset separate from the trial two-second immunity immediately after release.
- [ ] Start the safety timer when control is first lost. Refreshes, extra stacks, duration modifiers, alternating spells, new casters and repeated area ticks cannot restart or extend that deadline. At the limit, release all overlapping restrictions on the affected controls and allow time to act before reapplication. Do not remove unrelated statuses.
- [ ] Test spending stamina to struggle free, an escape skill, a usable consumable, an ally breaking the ice or cleansing, and a heavy impact. Try Unstoppable, Escape Artist and Strong Will. Compare a mage casting while rooted and a berserker spending rage to break ice. Automatic release must work without any escape skill, ally or resource.

### Game Lab recovery tests

- [ ] In **Playtest**, select the status, target and source. Display ordinary duration, effective duration, remaining safety time, current diminishing returns step, immunity, blocked inputs and release reason. Pause, step and replay. Verify actual movement and action inputs after release.
- [ ] Freeze a solo player and let poison kill the last enemy. With no allies or escape resources, confirm control returns within the configured maximum. Repeat with a disconnected grabber, an interrupted grab animation and a missing get-up event.
- [ ] Alternate five frost mages with stun and petrification sources, then leave the target inside a persistent frost field. Check that the player can move during the recovery interval, leave the field and resume normal actions. Verify the deadline survives refreshes and extended duration bonuses.
- [ ] Test host migration during a restriction and reconnect during recovery. Preserve time remaining, group history and immunity on the new host. Compare both clients' release times and confirm no full-duration restart, stuck input or duplicate release reward.

## Condition editor decisions

See [RPG-206 verification](#14-verify-the-condition-editor). A check stays open if it includes a later gameplay system or an outstanding review.

### 1. Find a property or an existing condition

- [x] Offer relevant subjects, group properties by subject, and support immediate search with configured synonyms. Let designers create a local check directly.
- [x] Show short explanations, examples from selected definitions, compatible comparisons and units. Explain missing context without blocking creation. Expand new checks for editing and generate a readable sentence.
- [ ] Share property discovery, filtering, descriptions and numerical inputs with Modifiers. Discover new compatible properties automatically. Conditions may read properties that modifiers cannot change.

### 2. Compare values

- [x] Offer comparisons appropriate to the property. Default numerical checks to a specific value. Select the unit automatically, offer points and percentages where meaningful and explain whether boundary values count.
- [x] Offer compatible comparison properties. Use **Property to check** and **Comparison property** when comparing two stats. Adapt [field names](terminology.md#name-fields-by-their-role) to the selected method.
- [x] Show both example values, update immediately when either changes, explain the result and quantify the required change where possible. Distinguish an unmet requirement from a missing input.
- [x] Keep optional calculations collapsed. Remember unfinished inputs within the edit, warn before discarding incompatible choices and generate a readable requirement.
- [x] Reuse the formula engine for calculated comparisons. Evaluation must only read inputs. With 30 stamina and a Heavy Attack cost of 24, requiring twice the cost gives a threshold of 48 and a shortfall of 18. Verify that Erik's stamina and the skill cost remain unchanged.

### 3. Combine requirements

- [x] Default to **All must be met**. Hide the relationship picker for a single ordinary check. Offer **All**, **At least one** and **None** with explanations generated from the actual requirements.
- [ ] Under **More options**, offer **At least**, **At most**, **Exactly** and **Between** with numerical counts. Explain what counts and include both endpoints for **Between**.
- [x] Create groups while adding requirements or group existing selections. Support nesting. Suggest an explicit name such as **Statuses on the target** and allow a custom name.
- [x] Move requirements by dragging or using a menu. Collapse groups into readable summaries. Show how many enabled requirements are met in each group.
- [x] Disable and restore checks or whole groups. Exclude disabled entries from counts and evaluation. Warn when disabling or removing an entry changes the rule. Preview the consequences of ungrouping and retain all child requirements.
- [ ] Distinguish **Not met**, **Not needed** and **Cannot check yet**. With Chilled or Frozen required, Chilled alone satisfies the group. A missing target leaves the check unavailable even if reversed.
- [x] Warn about contradictory, empty or impossible groups. Keep groups local by default, following [Decision 4](#4-keep-conditions-with-their-owner).
- [ ] Keep evaluation read-only. Verify that testing Frozen Execution with Erik and Frostbite reads stamina, wielding and statuses without spending stamina, applying a status or executing an effect.

### 4. Keep conditions with their owner

**Guideline.** Create the check where its meaning belongs. A skill checks whether it can be used, a trigger checks whether to respond to an event and an effect checks whether it should run. Share the owning behaviour when that also shares the rule.

- [ ] Add, edit, duplicate, disable and remove local checks without naming a separate definition or deciding about reuse. Verify that changing Heavy Attack's stamina requirement leaves Ice Nova unchanged.
- [x] Verify that existing shared conditions, links and saved customisations still work. Keep inherited checks read-only on the recipient and allow disabling them. Preserve the existing shared editor.
- [ ] During a walkthrough, check whether anyone needs to maintain the same rule across unrelated owners. Record the example if it arises. [Separate creation of reusable conditions](IDEAS.md#separate-creation-of-reusable-conditions) is a future idea. Completing the editor does not depend on building it.

### 5. Try temporary examples

- [x] Share temporary example controls across editors. Start collapsed, suggest the current owner and show relevant inputs only. Start from definitions or enter values manually. Mark temporary changes and support individual resets and reset all.
- [x] Compare the opening rule and current edit with the same example inputs. Update both results immediately. Explain each group, show shortfalls where possible and link results to the relevant checks. Distinguish unmet, unnecessary, disabled and unavailable checks.
- [x] Keep examples for the open session only. Verify that navigation preserves them and closing discards them without changing any draft or release. Use the same evaluator as gameplay. Explain missing support and reserve live simulation for Playtest.

### 6. Explain mistakes and conflicts

- [ ] Validate edits and changed references in context. Try contradictory thresholds, redundant or inherited duplicates, impossible counts, empty groups, missing references and cycles. Respect group relationships and exclude disabled checks from active logic.
- [ ] Show each underlying problem once, count it on collapsed groups and link to all affected controls. Explain corrections without changing rules automatically. Share the validation presentation and missing functionality tracking.
- [x] Keep validation separate from evaluation. A shortfall in Erik's Strength is a valid result. Only flag impossibility from known rules. Allow structurally valid drafts and unaffected previews while blocking publication of invalid or provably impossible active rules.

### 7. Count matching entities

- [x] Start with equipment. Choose whose items to check, which slots or subset count and what each item must satisfy. Support groups, selections and nested checks. Count a two-handed weapon once. Distinguish checking equipped pieces from requiring occupied slots.
- [x] Offer all, any, none, at least, at most, exactly and between. Explain empty collections and impossible counts. Preview temporary changes, inspect matches and show why an item failed. Test two items that each meet both requirements against two that meet only one apiece.
- [x] Share counts with formulas and modifiers. Verify that three Winter King pieces at 5% each give 15%. The gameplay system supplies the collection, groups and selections identify matches, and the condition tests the count. Add other collections as their systems become available.

### 8. Choose which value to check

- [ ] Suggest a value based on the owner and purpose. Show supported choices, included and excluded sources and example values. Keep units separate. Allow independent choices on both sides of a comparison and show how a change affects eligibility.
- [x] Flag custom choices, support reset to automatic and preserve existing behaviour. Use the shared stat calculation. Check for circular dependencies and test [weapon requirements](#weapon-equip-requirements) with Erik's ring included and Frostbite's own bonus excluded.

### 9. Decide when to check

- [ ] Let the owner supply the timing. Explain automatic choices, show supported alternatives and flag exceptions with a reset. Preserve saved timing. Show when values were read in the result and explain unavailable inputs.
- [ ] Keep one evaluation time per group. Test Erik's stamina on a trigger before paying the cost and Frozen on the effect when Frostbite hits. Verify a freeze applied between those events counts at impact.
- [ ] Where supported, compare retaining the result at application with checking again on each tick. For ongoing conditions, recheck when relevant inputs change. Keep live timing tests in Playtest.

### 10. Choose who or what to check

- [ ] Offer the character performing the action, target, weapon, skill, equipment and participants supplied by a trigger or effect where available. Use explicit labels and supported relationships such as self, ally, enemy and neutral.
- [ ] For **The target is Frozen**, read the current status regardless of who applied it. Use a [cooperative event trigger](#cooperative-event-triggers) to react when another player applies it. Defer checking who originally applied an existing status until gameplay requires that history.
- [x] Reuse the participant and targeting information supplied by the owning system. Show **Cannot check yet** when a required participant is unavailable. Keep trigger and effect conditions separate so each can be checked at its own event.

### 11. Edit in compact and expanded views

- [x] Show ordinary requirements as compact rows. **Edit** opens a row inline. Open new requirements for editing immediately.
- [ ] Offer **Expand editor** and a return to compact editing. Suggest expansion when space is tight and let the designer choose. Keep ordinary controls accessible in either view.
- [x] Use one session for both views. Keep unfinished changes, temporary example values, the original comparison baseline, expanded groups, selection and scroll position. Show the same calculations and validation issues in both views.
- [x] Navigate into a nested group and back to its parent without opening stacked windows or confirming changes. Keep the current group, owning entity and editing scope visible. Separate local edits from shared definition editing.
- [x] Try the [Frostbite example](README.md#one-editing-session-across-views) with both Confirm and Cancel. Return to the original location in either case. After confirmation, collapse the entry into a readable summary and mark pending changes on the owner.
- [ ] Verify keyboard access, accessible controls and focus restoration. Protect unfinished changes when leaving the session. Switching views alone must never discard work or prompt to save.

### 12. Disable, remove and restore requirements

- [ ] Disable individual requirements and whole groups. Preserve contents, order, group membership and earlier disabled states through restoration, saving, reopening and duplication. Exclude disabled entries from evaluation.
- [x] Show disabled entries collapsed within their original group. Count them there and across the editor. Navigate from the total to the affected entries. Distinguish local and inherited requirements and restore inherited entries from their current source.
- [x] Explain stricter or more permissive results. Warn about impossible counts without changing thresholds. Refresh previews and validation immediately. Offer Undo for reversible changes, including local removal, without losing unrelated edits.
- [ ] When disabling or removing the last active requirement leaves an owner unrestricted, show an immediate warning with **Undo**. Avoid a confirmation dialog. For Shatter, explain that it can now run whenever its trigger fires. Let the designer disable the behaviour where supported.
- [ ] Distinguish deliberately unrestricted behaviour from unfinished empty groups. Keep incomplete groups unavailable. The owner decides what no requirements means. Test that removing requirements never fires an effect or bypasses unrelated costs, cooldowns or restrictions.

### 13. Name and explain conditions

- [x] Generate a readable summary for every requirement. Leave local names optional. Suggest group names based on their contents, avoid embedding changing amounts in suggested names and refresh suggestions when contents change. Preserve custom names and offer **Restore suggested name**.
- [ ] Show effective numerical values, units, inclusive or exclusive boundaries and relevant timing or value choices. Adapt wording to the owner, use participant names in examples and make relationships explicit.
- [x] Structure complex summaries by group. Preserve nesting and make each **all** or **any** relationship explicit. Keep inactive and disabled checks distinct. Offer expandable details in place.
- [ ] Use shared descriptions generated from actual rules and explain unmet requirements from evaluation results. Keep wording consistent across editors and ready for localisation. Provide [optional design notes](#shared-design-notes) separately.
- [ ] Change Frozen Execution's stamina requirement from 25% to 40%. Check that draft summaries, inspection and draft previews agree, the published version stays unchanged and player-facing text never includes design notes.

### 14. Verify the Condition editor

RPG-206 covers condition authoring, examples and supported calculations. Use the [Frostbite walkthrough](README.md#condition-editor-walkthrough-rpg-206) and [weapon list](../../docs/screenshots/game-lab-condition-list.png). The [rule checks](../../tests/game_lab_condition_rules.gd) exercise shared logic. The [workflow checks](../../tests/game_lab_condition_workflow.gd) drive actual controls, save to a private library and publish an isolated release. Keep the [existing condition checks](../../tests/game_lab_conditions.gd) and [shared editor checks](../../tests/game_lab_conditions_ui.gd) alongside them.

#### Five implementation stages

1. **Find and compare.** Search relevant properties, distinguish both sides, choose units and value sources, and check a fixed value, property or calculation.
2. **Organise requirements.** Create local checks and groups, name them, move them, keep notes and use either editor size. Preserve inherited and shared checks.
3. **Evaluate.** Share comparison logic and matching item counts. Test equipment choices and calculations without changing the owner.
4. **Explain and recover.** Compare with the fixed opening rule, show shortfalls, review conflicts, disable, restore and undo.
5. **Verify and document.** Reopen a draft, check an isolated release, inspect the rendered controls, run regressions and record the next gameplay checks.

#### Seven completion checks

- [x] **First use.** Find the equipping character’s Strength separately from the weapon’s minimum. Follow the draft and save guidance.
- [x] **Progressive disclosure.** Start with a single local check. Expand groups, comparison adjustments, temporary inputs and optional notes when needed.
- [x] **Visual consistency.** Inspect the [compact view](../../docs/screenshots/game-lab-condition-compact.png), [group view](../../docs/screenshots/game-lab-condition-groups.png) and [comparison](../../docs/screenshots/game-lab-condition-comparison.png) at 1280 × 720. Read the result without relying on colour.
- [x] **Editing consistency.** Exercise both views, cancel a new requirement, edit a confirmed one and restore removed or disabled checks.
- [x] **Practical scenarios.** Use the 28 cases below with available definitions. Keep full live status and event examples as separate gameplay checks.
- [x] **Technical acceptance.** Run the condition suites, weapon, modifier, persistence and publication regressions, baseline and smoke checks. Inspect the logs for errors and warnings.
- [x] **Safeguards.** Keep one draft and fixed baseline across both views. Keep examples read-only and outside persistence. Preserve identities on cancel, disable, restore and selective undo. Verify the previous release independently of draft edits.

#### Practical scenarios

| Cases | What to verify |
| --- | --- |
| 1–3 | Add a 15 Strength requirement to Frostbite. Raise it above Erik’s example of 18. Cancel creation and verify the owner is unchanged. |
| 4–7 | Check stamina as a percentage. Compare two characters’ Strength. Double a 24-point cost and show the 18-point shortfall at 30. Repeat with a named formula. |
| 8–10 | Accept either of two checks. Group selected requirements. Move a check out and back. Use Strength and stamina until real Chilled and Frozen inputs are available. |
| 11–14 | Count three Winter King pieces. Require the group and material on the same piece. Count a two-handed weapon once. Compare equipped pieces with required occupied slots. |
| 15–18 | Disable an inherited requirement locally. Restore a group with one disabled child. Undo removing the last restriction. Keep unrelated edits when undoing removal. |
| 19–20 | Switch views at 20 and 25 with 15 as the baseline. Retain the group name and private note. |
| 21–23 | Locate conflicting thresholds. Identify duplicate checks. Flag a group that needs more matches than its enabled children. |
| 24–26 | Omit the target. Reverse the comparison and keep the result unavailable. Discard temporary example values on close. |
| 27–28 | Update the stamina threshold and keep notes out of the generated sentence. Save, reopen and publish to an isolated destination. Try passing and failing inputs. |

#### Remaining checks with other systems

- [ ] **Statuses and Triggers.** Check Chilled or Frozen with real statuses. Freeze a target after the trigger checks stamina and before the effect checks Frozen. Verify that only the effect sees the later change.
- [ ] **Effects and Playtest.** Compare sampling at application and on each tick with actual event participants. Test a teammate’s action without requiring historical caster tracking on a status.
- [ ] **Characters and Weapons.** Repeat the ring and candidate bonus test with live equip and unequip events. Verify the chosen policy on loss of eligibility, including planned penalties. Review how to present existing minimum level and Strength alongside custom checks.
- [ ] **Usability review.** Walk through the editor with another designer using only the keyboard. Check focus after closing, explanations of advanced choices and whether any separate creation workflow is warranted.

## Tags and property checks in conditions

**Check an existing property first.** Use tags for additional classifications shared by otherwise different definitions. Tags alone grant no behaviour. Traits provide capabilities, stats measure their strength and effects act on events.

### Condition preview in Game Data

- [x] In Step 10, select existing definitions for the actor, weapon, skill and target. Show a quick evaluation with the result, explanation and effective value sources for each check. Mark missing context as unavailable. Keep [interactive simulation and debugging](#playtest-simulation-and-debugging) in Playtest.

### Step 10 verification

[Try the RPG-157 editor](README.md#conditions-and-tags-rpg-157). The [shared checks](../../tests/game_lab_conditions.gd) and [editor checks](../../tests/game_lab_conditions_ui.gd) cover the following cases.

- [x] Compare compatible properties, references and stat units. Keep unavailable inputs distinct from zero and false. Support explicit existence checks.
- [x] Combine local and reusable checks, All, Any, None and negation. Preserve local changes by stable entry ID. Review removed overrides and reject cycles.
- [x] Count qualifying equipment pieces once, test individual slots and require occupancy when requested. Leave unrestricted inventory checks for an inventory provider.
- [x] Resolve relevant actor inputs at attack start, before stamina consumption and on impact. Check Erik at 24% and 25% stamina. Keep a projectile's original weapon and evaluate each supplied target independently.
- [x] Inspect sources, control duplicate tag grants, filter categories, preview replacements and test shared changes across save, reload, review and publication. Leave hierarchical tags in [Game Lab ideas](IDEAS.md#hierarchical-tags).

### Choosing a condition

- [x] In **Game Data → Conditions**, choose the acting character, weapon used, skill, source, target or related equipment. Offer compatible properties, references, stats, tags and traits.
- [ ] Register active statuses and surfaces when their systems can supply them.
- [ ] Read the effective value after inheritance and local overrides. Use existing references for weapon type, material, armour slot, class, subclass and race. Read wielding, combat method and damage type directly. Avoid maintaining extra tags for these same facts. Show the property and its source when explaining a match.
- [x] For a bonus to two-handed great axes, require **Weapon used → Wielding = Two-handed** AND **Weapon used → Weapon type = Great Axe**. Changing the grip or type must update eligibility without editing tags. A two-handed sword and an axe sitting in the backpack should fail this check.
- [x] For **Demon Slayer**, grant +25% damage when the struck target has the Demon tag. Use this cross-cutting tag when demons span multiple races or creature types. If Demon is a single race, check that race directly. Try a new tagged enemy and an untagged control. The same 100-damage hit should give 125 and 100 before defences. Tagging the attacker or their armour must never qualify the target.
- [ ] Check a capability through the relevant trait, such as Flammable or Sharpenable. For a required active status, check the status itself. Use a shared tag like Wet when Soaked, Drenched and Rain Exposure should all qualify for one effect.

### Examples for the editor

| Entity | Existing property or reference | Additional classification | Functional trait | Stat |
|---|---|---|---|---|
| Iron Sword | Material = Iron | Metal | Sharpenable | Weight |
| Warhammer | Damage type = Blunt | Royal equipment | Concussive | Base damage |
| Wooden door | Material = Wood | Ancient | Flammable, Lockable | Health |
| River | Surface type = Water | Liquid | Conductive Surface | Conductivity |
| Fire elemental | Creature type = Fire elemental | Elemental | Fire Immunity | Maximum health |
| Wolf | Creature type = Wolf | Beast | Pack Hunter | Movement speed |
| Plate armour | Armour type = Plate | Heavy armour | Reinforced | Protection |

- [ ] Compare an ordinary wooden door with an enchanted wooden door that has Flammable disabled. Both should match a Wood material check for crafting. Only the ordinary door should ignite. Adding an Ancient tag should leave both behaviours unchanged unless a rule explicitly checks it.
- [ ] In **Game Data → Tags**, group and filter tags by materials, equipment, combat, elemental properties, creatures, factions, environment, crafting, lore and custom categories. Allow inline selection and creation. Try Ancient, Sacred, Dragon-forged, Royal equipment, Quest-related and Goblin craftsmanship. Show **Used by** before changing a shared tag.
- [x] Change a Great Axe material to Mithril and verify that tags supplied only by the previous material disappear, other inherited tags stay current and the local Royal equipment tag remains.
- [ ] In **Inspect** and **Playtest**, trace each matched property, tag and source. Test two sources granting Metal. Removing one source must leave Metal available through the other. A single bonus matching by both tag and property should apply once. Audit existing tag-based rules and migrate references before retiring any redundant tags.

## Inheritance, duplicate sources and stacking

**Keep one active copy of each trait per entity.** Track all sources that grant it. Improve its exposed stats with modifiers when a material, enchantment or passive should make it stronger. Two different weapons can each have their own Concussive trait. A character can have Water Breathing from several sources and still breathe underwater only once.

### Agreed inheritance controls after RPG-150

The data model and existing picker writes are in place. Keep the following interface work for the editor phase.

- [ ] Allow direct edits. Highlight changed fields and show the current inherited value and Reset. Typing that value restores inheritance. A source change that happens to match a local override keeps the override. Reset follows the immediate parent through every generation.
- [ ] Default to **Inherit all** per list. Allow selection per source. Entering **Inherit selected** keeps every currently active grant checked. Preview the switch back to all, restore excluded grants and retain parameter edits. Show a custom indicator, a collapsed disabled section with a count and a separate review flag for new grants, even excluded ones.
- [ ] When a customised grant disappears, keep it inactive and offer **Keep as local** and **Discard**. Allow saving the unresolved draft. Block publishing it or breaking an existing published item. Show active duplicate sources separately and let designers disable one. Flag conflicting explicit values. A modifier that requires a missing trait should stay inactive until the trait exists.
- [ ] Show the full changes overview with counts per group and links to the affected entries. Offer individual, group and item resets with a preview and category selection. Protect identity, type and material. Leave local additions and inheritance modes unchecked by default. Keep resets in the editing session until Save and allow Cancel.

### Resolve inherited values and entries

- [ ] In Game Lab, show the definition, inherited value, local override and calculated result separately. Try Great Axe base damage 80, Iron Great Axe 80, Steel Great Axe 96 with the ×1.2 material factor and Frostbite with a fixed local base of 120. Change the type to 90. Expect 90, 108 and 120 respectively. Reset Frostbite to follow its type and material again.
- [ ] On Frostbite, inherit Sharpenable and Heavy Hitter from Great Axe and Magical Affinity from Mithril. Add Frostbound locally. Override a single Sharpenable setting, disable Heavy Hitter, then restore it. Verify that new type and material grants still reach Frostbite and that other axes remain unchanged.
- [ ] Keep track of which source supplies each entry. Property overrides affect that branch. Manage inherited modifiers and traits as [whole entries](#inherit-individual-entries). Disabling one inherited grant leaves independent sources intact. If two sources try to set different base values for the same trait, flag the conflict and offer to convert the extra adjustment into a modifier. Never let equip order choose the value.

### Decide which contributions count

| Kind | Default to test | Example |
|---|---|---|
| Tags and skills | One entry per identity, with all sources listed | A learned skill remains available after removing an item granting the same skill if its requirements are met. |
| Traits | One active copy per entity | Water Breathing from ancestry and a helmet works until the last source is gone. |
| Numerical modifiers | Add independent contributions under the stat's stacking rules | A helmet, breastplate, ring and passive granting +5 Strength each give +20. Removing the ring leaves +15. |
| Triggered effects | Run the same shared effect once per event unless explicitly configured otherwise | Ring of Endurance and Parry Recovery both link to Recover after parry. |
| Status applications | Resolve repeats on the status, then pass its effective contribution to the group | Refresh Exposed, track separate poison timers or cap the combined armour reduction across statuses. |

- [ ] Count one grant once even when several conditions match it. Distinguish two independent equipped items using the same bonus from two paths to the same inherited entry. Use stable IDs to track definitions and individual sources through equipment changes and save/load.
- [ ] Compare unique Water Breathing with Night Vision from race, helmet and passive. For Night Vision, try a Keep strongest group on the intensity modifiers. Removing the strongest source should reveal the next strongest intensity while keeping one active trait. Compare with additive fire resistance up to its cap.
- [ ] On a successful parry with enough missing stamina, verify the ring and passive restore 10 stamina together by default. In a separate trial enable one contribution per independent source, capped at three. Expect 20 with both, 30 with three and still 30 with four. Show the difference between repeated grants on one event and repeated events over time.

### Improve an existing trait with modifiers

- [ ] Start with a mace whose Concussive trait grants +20% stagger strength and a 5% base chance to apply Exposed. Give its material a modifier adding 10 percentage points to the stagger bonus and an enchantment adding 5 percentage points to the base chance. The result is one trait with +30% stagger strength and 10% base chance. Roll once on a qualifying hit before any separate follow-up.
- [ ] Target the existing trait's specific stat on the correct owner. Removing the enchantment returns the base chance to 5%. If the final Concussive source disappears, show both the missing requirement and any inactive modifiers. A modifier alone must never grant the trait or trigger its effect.
- [ ] In **Characters → Inspect** and **Playtest**, show active copies, granting sources, inherited values, applied modifiers and skipped contributions with reasons. Compare different equip orders, removing and restoring each source, two weapons with the same trait, save and reload, and the host and client event logs. Check for extra rolls, duplicate rewards and stale bonuses.

## Local and reusable resources

Start with the item or skill the designer is working on. A local entry belongs to that definition. A shared entry points to one reusable definition. A shared entry with overrides follows the original everywhere except the fields the designer changes for this use.

### Choose where a setting belongs

| What the designer adds | Where to keep it |
| --- | --- |
| A modifier | Create and duplicate within the owner. Reuse through inheritance, traits, formulas and selections. |
| An effect or trigger setting | Start locally. Offer a reusable definition and allow selected overrides when several owners need the same rule. |
| A condition | [Keep the check with its owner](#4-keep-conditions-with-their-owner). Preserve existing links and customisations. |
| A trait, status or skill, even one used by a single weapon | Keep a shared identity. Expose selected parameters on each use. All effects that check Burning should recognise the same status. |
| A stat | Share its meaning, units and limits. Store the value on the relevant owner or inherit it. |
| A material or calculation profile | Link a shared definition. Allow changes only to parameters the definition exposes. |
| A weapon type or armour type | Inherit its settings and grants. Keep individual changes on the item. |
| A tag or stacking group | Link the shared definition so every rule can recognise it. |
| An animation | Share the clip. Keep playback adjustments on the action that uses it. |

### Agreed local entry behaviour (RPG-151)

- [x] Keep optional names and generated summaries for local effects, modifiers, conditions and triggers. Require a name when promoting. Save the new shared definition independently, preserve the original slot, and leave the draft unchanged if the save fails.
- [x] Allow schema-valid overrides without designer permissions. Duplicate local entries and their nested conditions independently. Keep shared references, disabled grants, selections and per-use overrides.
- [x] Evaluate nested All and Any groups with optional negation of comparisons or groups. Allow mixed shared and local children. Count each shared effect once per eligible event. Roll independent local effects separately and stack independent numerical modifiers.
- [x] Check effective changes to other definitions before saving shared effects, modifiers, conditions or triggers. Keep metadata-only edits and fully masked changes quiet.
- [ ] Add the dedicated controls below during the editor phase, including full affected-user details. Keep [designer profiles](IDEAS.md#designer-profiles) in Game Lab ideas.

### Create, reuse and edit safely

- [ ] In an item or skill editor, offer **Add locally** and **Link existing** where appropriate. Try +10 Strength or a condition that checks whether health is below 30%. Neither should need a separate library name or a decision about reuse. For shared-only resources, offer **Create new** and return to the same draft with the new definition selected.
- [ ] Give each local entry a stable ID inside its owner. Reorder the list and verify that an inherited override still points to the correct entry. When promoting an entry, give the shared definition its own permanent UUID and store it in its own UUID-named `.tres` file. Keep the original entry ID for the link and preserve existing overrides.
- [ ] On Flaming Sword add **On successful hit → 25% chance → Apply Burning**. Choose **Save as reusable**, name the effect **Ignite** and replace the inline effect with a link in the same slot. Verify one chance roll per qualifying hit, including after saving and reloading. A miss makes no roll.
- [ ] Show **Default**, **Inherited from…**, **Shared**, **Local**, **Modified**, **Disabled** and **Calculated** where relevant. Show the source alongside changes, for example **Shared · Ignite** with **Chance · Modified here**. Offer **View original**. If saving **Edit original** changes another definition's effective behaviour, show affected users, for example 12 weapons, 4 skills and 3 NPCs, and identify which values will stay overridden.
- [ ] Let **Make local** detach a copy with the current values where local entries are allowed. Keep links to shared identities such as Burning. **Duplicate** creates an independent definition with a new ID. **Restore inherited** removes only the chosen override and follows the current source again. Verify that cancelling any of these operations leaves the draft intact.

### Example of a shared effect with overrides

- [ ] Expose application chance and Burning duration on Ignite. Start with 25% chance and 6 seconds. Chance controls whether Ignite applies Burning. Duration controls how long this application lasts. Other sources of Burning keep their own settings or follow the status default.

| Weapon | Chance | Duration | After changing Ignite to 8 seconds |
| --- | --- | --- | --- |
| Flaming Sword | 25% shared | 6 s shared | 25% for 8 s |
| Fire Axe | 40% local | 6 s shared | 40% for 8 s |
| Dragon Spear | 60% local | 10 s local | 60% for 10 s |

- [ ] Restore only Dragon Spear's duration. Expect 60% for 8 seconds. Change the shared chance and confirm that only Flaming Sword follows it. Verify that each weapon still applies the same Burning status and that interactions recognise it.

### Visibility for unique skills

- [ ] Give Frostbite's **Frozen Cleave** a shared skill ID so loadouts, AI, combos, progression and animation assignments can all refer to it. Show its source in the skill editor and provide a link back to Frostbite.
- [ ] Offer **General** and **Unique to…** visibility. Show Frozen Cleave when editing Frostbite. Hide it by default when browsing ordinary Great Axe skills. Let designers include unique skills in the full library, search by skill or source and inspect existing links even when a filter would hide the skill.
- [ ] Check gameplay availability separately through grants and requirements. Including unique skills in a search should never grant one or add it to a random skill pool. Equip Frostbite, verify the grant, then unequip it. Remove only Frostbite's grant, preserve any independent learning or grants and recheck equipment requirements.

## Mandatory and optional properties

- [ ] Show the requirement beside each property and a count of unresolved requirements beside each property group. Keep the source of a value separate from its review state. A designer should be able to see both **Inherited from Great Axe** and **Needs review**.
- [ ] Check the value the item will actually use after resolving shared links, inheritance, local changes and calculations. A valid inherited value satisfies the field requirement. Each child still tracks whether its creator has confirmed that inherited value. Show where to fix a missing or invalid value.

| Requirement | What the editor should do | Example |
| --- | --- | --- |
| Required | Flag a missing value on save. Require a valid value before publishing. | Name, weapon type on a weapon, wielding on a type |
| Required with default | Supply a starting value. Ask the designer to review or accept it once. | Weight, base damage, proficiency profile |
| Conditional | Explain what activates the requirement. Check it only when that feature is in use. | Compatible ammunition for a bow that fires arrows |
| Optional | Allow the field to stay empty without a warning. | Description, bonuses, unique skills |

### Example of creating the Great Axe weapon type

| Property group | Requirement for this example |
| --- | --- |
| Name, wielding and combat method | Required. Choose Great Axe, Two-handed and Melee. |
| Primary physical damage type | Required. Choose Slashing for Great Axe. All weapons of this type inherit it. |
| Base damage, weight and proficiency profile | Required with defaults. Review once on the type. |
| Basic attack and compatible animation | Required. Check the animation assigned to the selected attack. |
| 3D model | Required for a playable weapon at publication. Allow a model inherited from the type. Keep drafts editable while art is missing. |
| AI behaviour | Conditional on NPC use. Check for compatible behaviour when enabled. |
| Ammunition compatibility and capacity | Conditional on the weapon using ammunition. |
| Block, parry, additional attacks, traits, modifiers and special effects | Optional. A weapon can work without granting these abilities. |

### Weapon editor navigation

- [x] RPG-208. Check the [Library](../../docs/screenshots/game-lab-weapon-library.png), [weapon filters](../../docs/screenshots/game-lab-weapon-choose.png) and [editor](../../docs/screenshots/game-lab-weapon-navigation.png) in sequence. Check the [nine navigation behaviours](#navigation-panels-across-game-lab) with both panels pinned, a scrolled list and a pending edit. See the [interaction test](../../tests/game_lab_weapon_navigation.gd).

- [x] RPG-207. Click a weapon in the Game Data list to edit it directly. Keep the Library, weapon search, filters and main tabs accessible. Verify switching weapons with changes, staying after a failed save, restoring panels and opening Requirements. See the [rendered walkthrough](README.md#try-the-frostbite-editor) and [list interaction test](../../tests/game_lab_weapon_navigation.gd).

RPG-169 implements the first [weapon editor walkthrough](README.md#try-the-frostbite-editor). The [automated test](../../tests/game_lab_weapon_design.gd) covers the existing trigger and stat system. Keep checks for future combat behaviour and user walkthroughs open. The Stats page currently lists weapon values. A full source breakdown, round trips into Animation and Playtest, broader validation reuse, standalone status links and the Modifiers review remain open.

- [x] Under **Properties**, show **Identity**, **Physical properties**, **Damage**, **Impact**, **Defence** and **Requirements** for the Iron Great Axe. Include durability and effectiveness in Physical properties. Show **Ammunition** only when relevant.
- [x] Under **Abilities**, group **Skills**, **Traits**, [Effects](#weapon-effects-overview) and **Modifiers**. Under **Additional**, group [Stats](#weapon-stats-overview), **Proficiency**, **Tags** and **References**. Use the same organisation when creating and editing a weapon.
- [ ] Offer **Open in Animation** and **Try in Playtest** for the selected weapon. Follow the [navigation rules](#following-links-between-editors) on return. Keep character data out of weapon inspection. Review existing settings before relocating fields so that saved values and overrides survive.

### Weapon skill slots

- [x] Start with seven fixed core attack slots for all weapon types. Use **Light basic**, **Heavy basic**, **Horizontal**, **Underhand**, **Overhead**, **Thrust** and **Special**. Let weapon types disable slots they do not use. Keep the existing moveset assignments available for review when mapping older records, including non-attack skills.
- [x] Equip **Shaft bash** through **Thrust** on the Great Axe moveset. Keep its dedicated Bash animation. Verify the same move no longer appears under Other actions and the Executioner’s Great Axe still omits it.
- [ ] Try the same slot names with a bow. Test filtering compatible skills by weapon category and slot, for example **Light basic → Quick Shot** and **Heavy basic → Charged Shot**. Leave unrelated slots disabled. For future discussion, could the game display the assigned skill name or a weapon-specific label while the editor and saved slot identifiers stay consistent?
- [ ] Follow the [ten moveset rules](README.md#direct-configuration-and-optional-reuse). Configure a weapon type directly, leave a slot empty, save its assignments as a reusable moveset and select a compatible moveset. Verify that direct assignment creates no local moveset entity.
- [ ] Inherit default assignments from the weapon type with or without a reusable moveset. Replace Overhead on the Iron Great Axe, check that other axes keep their defaults and restore that slot without changing the rest. Keep [learnable fighting styles](IDEAS.md#learnable-fighting-styles) for later discussion.

- [ ] In **Weapons → Skills**, inherit supported attack slots from the weapon type and default skill assignments from the moveset. Show the source of each. Let a weapon enable, disable or lock an individual slot. Show the unlock requirement for a locked slot. An enabled slot with no assigned skill is **Empty**.
- [ ] Preserve the assigned skill and its settings when disabling a slot. Show **Disabled slots** collapsed with a count. Re-enable the slot to recover its configuration. Disabling one slot leaves the same technique available in other compatible slots unless a separate rule restricts the technique.
- [ ] Mark local changes and offer selective reset for slot availability and skill assignment independently. Test changing the Iron Great Axe’s Overhead assignment and disabling that slot. Restore only its inherited availability and verify the custom skill is still assigned. Reset the assignment separately. Leave other slots and other weapons untouched.
- [ ] Keep character-specific unlocks, temporary restrictions and learned replacements in the [character loadout](#loadout-and-skill-availability). Verify that an eligible character can choose another compatible skill without changing the weapon or shared moveset.

### Skill compatibility with weapons and slots

- [ ] In **Skills → Compatibility**, use existing selections, conditions and tags to match weapons automatically. Choose one or more compatible attack slots. Support individual weapon exceptions under **Always include** and **Exclude**. Show which weapons match and explain the rule or exception behind each result.
- [ ] Try Frozen Cleave with two-handed axes in **Heavy basic** and **Overhead**. Verify that a new matching axe qualifies automatically. Exclude the Iron Great Axe, check the explanation and remove the exception to restore automatic matching. Test including an individual weapon outside the normal selection.
- [ ] In **Weapons → Skills**, show compatible skills for the chosen slot first. Keep other skills discoverable with a reason for each unavailable choice. Distinguish an equipment restriction, an incompatible slot and a missing or incompatible animation. A weapon exception cannot supply a missing animation.
- [ ] Keep compatibility separate from granting, learning and equipping a skill. Verify that matching Frozen Cleave makes it an option for the designer without adding it to the weapon or teaching it to Erik.

### Available skills and default assignments

- [ ] Use the moveset for default slot assignments. In **Weapons → Skills**, list **Additional granted skills** separately and offer **+ Grant skill** without requiring a slot. Try granting Frozen Cleave and Ice Nova through Frostbite. Neither grant should change the moveset.
- [ ] Apply the same rules to all skill sources, including equipment, classes, traits, progression and temporary statuses. Add a grant to **Available skills** when its source becomes active. Keep [progression reward draws](#shared-random-selection) separate from active grants. Show each skill once with every source listed.
- [ ] Let the player choose a compatible slot. Gaining a skill leaves existing valid assignments untouched. Equip Frostbite, check that Frozen Cleave is available for both Overhead and Special, then assign it to one of them using the [move and swap rules](#moving-and-swapping-skills).
- [ ] When a source is lost, remove only its grant. Check that an independently learned copy or another active grant keeps the skill available, subject to its requirements. Test a status expiring and a trait being removed as well as a weapon change.
- [ ] Remember assignments per weapon loadout. If an assigned skill becomes unavailable, restore the previous compatible and available choice, then try the moveset default. If neither works, show an empty slot and explain why. Re-equip Frostbite and restore its valid choices without duplicating skills.

### Moving and swapping skills

- [ ] In movesets and character loadouts, allow each skill in only one active slot at a time. When the designer selects a skill already assigned elsewhere, show its current slot, for example **Frozen Cleave is already assigned to Overhead**.
- [ ] Offer **Move here** for a compatible destination. Show which assignment it replaces and which slot will become empty. Offer **Swap skills** only when both skills fit their new slots. **Cancel** leaves both assignments untouched.
- [ ] Try moving Frozen Cleave from Overhead to Heavy basic and swapping it with a compatible Heavy Cleave. Preserve inherited assignments and show local changes. Test selective reset after a move or swap. Check that the active loadout stays free of duplicates and that unrelated slots and the shared moveset stay unchanged.

### Weapon traits and linked properties

- [ ] In **Weapons → Traits**, show inherited traits from the weapon type and material, with the source beside each. Default to **Inherit all**. Switching to **Selected only** keeps all currently active traits selected.
- [ ] Allow additions on **This weapon** and let designers disable inherited traits individually. Show **Disabled traits** collapsed with a count and a restore action. In **+ Add trait**, show compatible choices first. Explain unavailable choices and provide a link to create a trait.
- [ ] Expand a directly assigned trait to edit only its [exposed numeric settings](#assign-a-trait-and-override-individual-settings). Show the inherited value, highlight individual changes and offer a reset for each one. List the modifiers, effects, conditions and skills the trait provides. Link any [damage additions or conversions](#primary-damage-type-and-additional-damage) to the weapon damage breakdown. [Open linked definitions](#following-links-between-editors) in their dedicated editors.
- [ ] Show the same trait once with all its sources. If both Great Axe and Iron grant it, removing one source leaves the trait active. Hide the properties it supplies when the last active source is removed or disabled.
- [ ] Give Great Axe a Concussive stagger bonus of 25%. Add a separate +15% stagger modifier to the Iron Great Axe. With additive stacking, verify +40% on this weapon and +25% on other axes. Disabling Concussive leaves the independent modifier in place. Apply the same rules in Stats.
- [ ] To change the capabilities of one axe, disable inherited Concussive and add Freezing Impact independently. Other axes retain Concussive. Re-enabling Concussive keeps Freezing Impact assigned. Creating a variant must leave the original assignment untouched.

### Trait compatibility

- [ ] In **Game Data → Traits**, keep **Compatibility** optional and collapsed by default. Allow direct trait links and reuse existing selections and conditions for broader rules. Check active traits from the weapon, its type and its material together. Show problems beside the affected assignments even when the rules are collapsed.
- [ ] **Incompatible traits** — Mark Permanently Dull as incompatible with Sharpenable. Try both assignment orders and an inherited conflict. Explain which traits conflict and link to both sources. Offer to disable an inherited entry or remove a local assignment. Never silently remove a trait.
- [ ] **Required traits** — Make Edge Retention require Sharpenable. Inheriting Sharpenable satisfies the rule. Disabling its last active source should show “Edge Retention requires Sharpenable” with a way to add or restore it. Allow draft saves but block publication for missing required traits or incompatible pairs.
- [ ] **Optional warnings** — Try a designer warning when two traits convert all physical damage to different types. Show the explanation and links to both traits. A warning alone allows publication and leaves damage calculations unchanged.

### Weapon effects overview

In **Weapons → Iron Great Axe → Effects**, show **Effect**, **Trigger**, **Chance**, **Conditions** and **Source** in a read-only overview. Keep [**+ Add effect**](#adding-effects-to-a-weapon) available. Make changes through the source or effect editor. Show [validation messages](#validation-across-game-lab) beside affected entries.

- [ ] Expand **Weapon effects** by default. Try Apply Chilled on a successful hit with a 25% chance from Deep Freeze.
- [ ] Collapse **Skill effects** by default and show the count. Expand to see Knock Down from Heavy Cleave.
- [ ] Collapse **Disabled effects** by default and show the count. Disable the only source of an effect and verify that it moves here. Restore the source and verify the counts update.
- [ ] [Link each effect and its sources](#following-links-between-editors). Open Apply Chilled to inspect the effect or Deep Freeze to inspect the trait that grants it.
- [ ] Link the applied status separately. Open Chilled to see what the status does and return to the same weapon draft.
- [ ] Keep permanent numerical modifiers in their property sections. Show Deep Freeze’s added frost damage and penetration under **Damage** without duplicating them as triggered effects.
- [ ] Show the [weapon on its own](#inspecting-a-weapon-on-its-own). Changing the wielder or applying a temporary buff during Playtest must leave the overview unchanged.
- [ ] Show [each shared effect once with all its sources](#shared-effects-with-multiple-sources). Disable one source and check that another active source keeps the effect active. Keep independent local effects separate even if their names match.

### Search and filter weapon effects

Reuse search and filtering across Game Lab where it helps, including Traits, Skills and Modifiers. Share the controls and behaviour, with relevant fields and separate state for each list. Keep the [category browser](#one-filters-dropdown) compact. Searching the selected axe’s effects should leave the weapon list unchanged.

- [ ] Search by effect, status, source, trigger and condition names. On the Iron Great Axe, try Chilled, Deep Freeze, Critical hit and Target is wet.
- [x] Keep search visible and advanced filters collapsed by default.
- [ ] Populate filter choices from the available entries. Offer relevant sources, triggers, effect types, applied statuses, targets, activation conditions and enabled states.
- [ ] Combine search with multiple filters. Try Chilled with **Critical hit** and **Traits**. Verify that a single source meets all criteria, even when several sources grant the same effect.
- [ ] Show each active filter as a removable selection. Remove the trigger filter and keep the search text and source filter.
- [ ] Show matches and totals for each section, such as **Weapon effects (1 of 8)**. Count a grouped effect once, regardless of how many sources match.
- [ ] Temporarily expand collapsed sections containing matches, including Skill effects and Disabled effects. Searching leaves the effects themselves unchanged.
- [ ] Highlight matching sources within a [grouped effect](#shared-effects-with-multiple-sources). Search for Deep Freeze and check that other sources of Apply Chilled remain distinguishable.
- [x] Restore the previous expansion state when the search and filters are cleared.
- [ ] [Follow a link and return](#following-links-between-editors). Keep the search, applied filters and expanded results intact.
- [ ] Offer **Clear all** to clear the search and filters for this list in one action, including when nothing matches.

### Shared effects with multiple sources

Test the Iron Great Axe with three traits referencing the same **Apply Chilled** effect.

| Source | Trigger | Condition | Chance |
|---|---|---|---|
| Deep Freeze | Successful hit | Target is wet | 25% |
| Frostbite | Critical hit | None | 100% |
| Winter’s Wrath | Successful hit | Target is bleeding | 40% |

- [ ] Group references to the same reusable effect automatically by definition ID. Expand **Apply Chilled** to compare its sources and inspect each source separately.
- [ ] Add an independent local effect also called Apply Chilled to a trait. Verify it gets its own row even if its settings match.
- [ ] Show **3 sources** on the collapsed shared effect. Keep the independent effect out of this count.
- [ ] Show each value the active sources share directly in the row. Try setting every chance to 25% while leaving the triggers different.
- [ ] Show **Multiple** for different triggers and **Varies** for differing chances or conditions. Restore the example values and verify the expanded rows still show each actual setting.
- [ ] [Link each source](#following-links-between-editors) to its own assignment. Verify that opening Winter’s Wrath takes the designer to the correct trait.
- [ ] Mark disabled sources clearly. With Deep Freeze disabled, show **2 active, 1 disabled** and keep the shared effect active. Move the effect to **Disabled effects** only when its last active source is disabled.
- [ ] Before removing a source, explain which sources will still grant the effect or that the weapon will lose it. Recalculate the summary after removal.
- [ ] Show a combined activation chance only when the shared calculation can establish it for the stated conditions. Never add the displayed percentages together. Grouping rows leaves the [existing activation rules](#agreed-local-entry-behaviour-rpg-151) unchanged.

### Inspecting a weapon effect

- [ ] Start with compact rows. Expanding **Weapon effects** should leave individual rows collapsed.
- [ ] Expand **Apply Chilled** with the arrow beside its name. Show the details directly below the row without leaving the Iron Great Axe draft.
- [ ] Keep the condition count visible on collapsed rows. Show **1** for Apply Chilled and **None** for an unconditional effect. Expand to read “Target must be wet.”
- [ ] Show only relevant fields. For Apply Chilled, show the struck enemy, Chilled, one stack and five seconds. For Restore Stamina, show the wielder and 10 stamina. Omit status duration and stacks for instant recovery.
- [ ] [Link the referenced definitions](#following-links-between-editors). Let the designer inspect the effect, the Chilled status and the Deep Freeze trait separately. Show Great Axe as the source when it grants Deep Freeze.
- [ ] Show the 25% chance from Great Axe as read-only on the receiving axe. Explain which trait supplies it and where the shared value can be changed.
- [ ] Offer an optional **Explanation** generated from the current settings. Before the override, show “When this axe hits a wet enemy, it has a 25% chance to apply one stack of Chilled for five seconds.” Verify the explanation follows the change to 40% and returns to 25% after reset.
- [ ] Expand Apply Chilled and Apply Exposed together for comparison. Closing either row leaves the other open.
- [ ] Keep details read-only. Follow the source link to change an exposed value on this axe or open the appropriate definition to edit shared behaviour. Return with expanded rows and unsaved edits intact.

### Changing a trait that grants an effect

In **Weapons → Effects**, show the trait granting Apply Chilled. For inherited Deep Freeze, offer **Disable Deep Freeze**. For a direct assignment, offer **Remove Deep Freeze**. Keep the effect details read-only. Assigning a different trait is a separate action.

- [ ] Apply changes to the chosen weapon assignment. Never silently edit the shared trait. Cancel and verify that the weapon draft, Deep Freeze and all other weapons are unchanged.
- [ ] Before disabling or removing a trait, compare everything the weapon will lose, keep or gain. Disabling Deep Freeze removes its 20% additional frost damage, 40% frost penetration and 25% chance to apply Chilled.
- [ ] Open **Create a variant** from either **Effects** or **Traits**. Copy [the current configuration](#starting-values-for-a-trait-variant) of Deep Freeze into a new trait draft named Frost Infusion. Remove Apply Chilled from the copy and keep both frost bonuses.
- [ ] Save Frost Infusion as an independent reusable trait. Assign it separately on this axe. Verify that creating or assigning it leaves Deep Freeze untouched and that subsequent edits to Deep Freeze leave the variant unchanged.
- [ ] Disable inherited Deep Freeze and re-enable it later. Retain the Frost Infusion assignment throughout.
- [ ] If another active source still grants the same effect, explain why the effect will remain and link to that source. Verify that the effect stays active after the change.
- [ ] Keep [exposed numeric settings](#assign-a-trait-and-override-individual-settings) editable only on a direct assignment at its owner. Changing the chance alone needs no variant. Removing the effect requires changing the trait assignment.

### Starting values for a trait variant

**Create a variant** copies the configuration shown where the designer starts. Open an editable draft without asking which values to copy.

- [ ] From **Weapons → Traits** or **Weapons → Effects**, start with a directly assigned Deep Freeze granting 20% additional frost damage and 40% frost penetration. Override these on the Iron Great Axe to 30% and 60%. Create Frost Infusion from this axe. Use 30% and 60% as the new defaults. Verify that a second weapon assigned Frost Infusion gets both values and the axe has no redundant overrides.
- [ ] From **Game Data → Traits → Deep Freeze**, create a variant of the shared definition. Check that the draft starts at 20% and 40% regardless of the axe's changes.
- [ ] Let the designer edit the draft before saving. Remove Apply Chilled and adjust frost penetration. Check that the removed effect leaves no overrides behind and that Deep Freeze and its other assignments remain unchanged.
- [ ] Follow the [local entry rules](#agreed-local-entry-behaviour-rpg-151). Copy local components independently and preserve references to reusable definitions. Removing a link from the variant leaves the shared definition intact.

### Adding effects to a weapon

- [x] In **Weapons → Effects**, use **+ Add effect** to assign permanent weapon effects through traits. The trait can own a local effect or link a reusable one. Keep effects on skills and statuses with their respective definitions. Offer the following three choices.
- [ ] **Add to an existing trait** — Open the chosen trait and [configure the effect](#add-an-effect-and-choose-its-trigger). Show which other items use the trait before changing its shared definition. For a change to this axe alone, offer [**Create a variant**](#changing-a-trait-that-grants-an-effect) and add the variant independently.
- [ ] **Create a new trait with this effect** — From the Iron Great Axe draft, create Executioner. Restore 10 stamina to the wielder when this axe kills an enemy. Return to the draft with Executioner assigned and show it as the source.
- [ ] **Find a trait with this effect** — Search for traits that restore stamina. Show their triggers and amounts. Choose the existing Executioner and check [compatibility](#trait-compatibility) before assignment. Keep a single active copy if already inherited.
- [ ] Test each route separately. Preserve unsaved weapon edits on return or cancellation. Verify that one qualifying kill restores 10 stamina once. Removing the last source of Executioner removes the benefit and leaves no independent effect on the axe.

### Validation across Game Lab

Reuse the same severity labels, explanations, links, suggested actions, counts and filters across Game Lab. Keep each editor’s checks specific to its data. Use the existing [flags and prerequisites](README.md#outstanding-work) and [publication checks](#check-dependencies-before-publishing). Test the following in **Weapons → Iron Great Axe → Effects**.

- [ ] Recheck affected entries when the weapon, an assignment or a linked definition changes. Try changing a shared condition while another effect on this axe remains valid.
- [ ] Distinguish **Error**, **Warning** and **Information** with visible text. Try a missing required status, a 0% activation chance and a notice that a trigger is planned. Explain when an issue blocks publication.
- [ ] Describe what the current data establishes in plain language. For Bleeding that requires piercing damage, show “This axe currently provides no piercing damage. A skill or temporary effect could provide it.” Leave combat outcomes to Playtest.
- [ ] Link each issue to its source and relevant field. For the piercing warning offer **View damage**, **View condition** and **Open trait**. In a grouped effect, identify the affected source.
- [ ] Suggest fixes without changing data automatically. For a missing Chilled status, offer **Select status**, **Create status** or **Flag for later** through the owning editor. Flagging alone leaves the missing link unresolved.
- [ ] Allow the incomplete weapon to be saved and reopened as a draft with the relevant issues still visible.
- [ ] Block publication for invalid or unsupported required behaviour, including an unresolved status or an enabled effect that requires an unavailable trigger. A planned option shown for information, a valid 0% chance or the absence of piercing damage on the axe alone should not block publication.
- [ ] Clear resolved validation messages automatically. Link Chilled and check that its error disappears while unrelated warnings remain. Preserve independent manual reminders.
- [ ] Use the [shared filters](#search-and-filter-weapon-effects) to show entries with problems and narrow by severity. Check that the selected source and its problem remain easy to find.
- [ ] Keep the problem count beside **Effects** even when collapsed or filtered. Try one error and two warnings. Fix the error and check that the count drops from three to two.

### Weapon stats overview

- [x] List numeric properties and active optional and trait-granted stats in **Weapons → Stats**. Show **+ Add stat** when optional stats are available. Show the base, source and bold total once per stat, with separate lines for each modifier and its source.
- [x] Offer **All stats**, **Modified only**, **Positive**, **Negative** and **Overridden**. Keep the whole calculation visible for matching stats. Use the stat’s beneficial direction for green and red, blue for local changes and yellow for conditional or unavailable rules. Keep signs and units visible.
- [x] Expand a stat in place to inspect its calculation. Keep source names and totals informational. **Edit** opens the same local value used by the property, Modifiers or Traits. **Confirm** keeps it in the draft. **Cancel** discards the row edit. Restoring or retyping the inherited value clears just that override. Keep shared editing under **Shared definitions**.
- [x] Verify the [Iron Great Axe example](README.md#edit-values-in-stats) with 80 damage, −5 from Poor Craftsmanship and +15 from Heavy Hitter. Count each bonus once for a total of 90. Change a bonus in Stats, restore it in Modifiers and verify the same assignment in Traits after saving and reopening. Keep wielder modifiers separately expandable and outside weapon totals.
- [x] Grant Sharpness through Sharpenable. Change its base from 20 to 25 on one axe, verify a sibling still has 20 and restore inheritance. Respect locks and keep planned settings read-only.
- [ ] During the independent walkthrough, check that the difference between editing a base and editing one of its modifiers is clear without a tour.

### Inspecting a weapon on its own

- [ ] In **Game Data → Items → Item definitions → Weapons**, show the weapon’s own values, including inherited properties, material, local changes and applicable bonuses from the weapon itself. Do not select or apply a character. Inspect the same Iron Great Axe after switching characters and changing their stats, equipment, proficiency and active effects. Verify that every weapon value stays the same.
- [ ] Show character-dependent rules as written, such as **Requires 15 Strength** or **+2 damage per point of Strength**. Keep those rules visible without adding a wielder’s bonus to the total or judging eligibility. Use **Characters** for equipment eligibility and **Playtest** for the attack result.

### Conditional weapon properties

- [ ] Remove the separate **Ranged combat** and **Magic** groups from weapon properties. [Follow links](#following-links-between-editors) to the skill for range, mana cost and cooldown, to the action for projectile speed and timing, and to effects for their results. Keep weapon spell power available through optional stats and modifiers. Check for saved values before moving or hiding fields.
- [ ] Show **Ammunition** only when relevant. Edit compatible ammunition through the existing selection system and set capacity on the weapon or its type. Keep consumption on the skill, reload timing on the action and ammunition effects on the ammunition item. Verify that an ordinary Iron Great Axe shows none of these groups.

### Weapon material and weight

- [ ] In **Physical properties**, show one **Material** beside **Weight**. Use the existing material link and show its source. Keep **Weapon type** in Identity. Leave [materials by weapon part](IDEAS.md#materials-by-weapon-part) for future discussion.
- [ ] Calculate weapon weight as **base weight from the weapon type × the selected material’s weight multiplier**. Default the multiplier to **1.0**. Show both inputs and the result in kilograms. Leave armour weight rules unchanged.
- [ ] Try a Great Axe weighing 8 kg with Iron ×1.0. Change the material to Mithril ×0.5 and check that the weapon weighs 4 kg. These are example values for this test only.
- [ ] Set the weapon to 5 kg and mark the local override. Change the material back to Iron. Keep 5 kg and show 8 kg as the automatic value. Verify that **Restore automatic** or entering 8 kg manually removes the override. Switch back to Mithril and check that the weight follows the calculation again.

### Item durability

- [ ] In **Physical properties**, show the maximum durability and how it was calculated. The selected material supplies the base durability. Apply eligible modifiers, including those granted by traits, through the existing modifier rules.
- [ ] Try an Iron Great Axe with example values. Iron supplies 100 durability and a Reinforced trait adds 20, giving a maximum of 120. Remove the trait and verify the maximum returns to 100.
- [ ] Track current durability on each individual item. At zero durability, the item becomes unusable and stays in the inventory. Verify that the player cannot attack with the axe and that saving and reloading preserves the same axe, its traits and its enchantments. Keep effectiveness separate. Leave wear triggers, base rates and repairs for [future discussion](IDEAS.md#durability-and-effectiveness).
- [ ] Set the base maximum effectiveness to **100%** for every item. Check that changing the equipment type or material leaves this base unchanged. Let traits and other modifiers raise or lower **Maximum effectiveness** independently of maximum durability and both loss rates. Show the base maximum, each adjustment and the resulting limit. Respect the existing permission to modify this property.
- [ ] Try an Iron Great Axe with a maximum effectiveness of 100%. A trait adding 10 percentage points raises the limit to 110%. Remove the trait and verify the limit returns to 100%. Check the limit separately from the axe’s current effectiveness.
- [ ] While durability is above zero, let wear reduce attack damage to a minimum of **10% of normal weapon attack damage**. Apply this limit to wear alone. Resolve defences and each effect’s own conditions as usual.
- [ ] Try Frostbite at minimum effectiveness with durability remaining. A 100-damage attack starts at 10 damage before target defences. Give it a test trait with a 25% chance to apply Chilled on a successful hit. Verify one roll at 25% per qualifying hit and no roll on a miss. At zero durability the attack is unavailable.
- [ ] Let traits and other modifiers increase or decrease **durability loss** and **effectiveness loss** independently. A trait can affect either rate or both. Apply the existing modifier rules and respect each rate’s permission to receive modifiers. Changing a rate affects future losses while preserving current values and maximum durability.
- [ ] Try an Iron Great Axe that loses 2 durability points and 2 percentage points of effectiveness per hit in this example. Start at 100 durability and 100% effectiveness. A trait that halves durability loss should leave 99 durability and 98% effectiveness after one hit. Repeat from the same starting values with a modifier that halves only effectiveness loss and expect 98 durability and 99% effectiveness. With both active, expect 99 durability and 99% effectiveness.

### Weapon equip requirements

- [ ] In **Weapons → Requirements**, let designers leave the list empty. Use **+ Add requirement** to set a condition on who can equip the weapon. Use the existing condition editor for local rules and links to reusable conditions. Keep advanced settings and nested **All** and **Any** groups collapsed by default.
- [ ] Inherit requirements from the weapon type and show each source. Allow additions, overrides and disabling individual inherited requirements on one weapon. Offer a reset to the inherited rule. Verify that changing the Iron Great Axe leaves other Great Axes untouched.
- [ ] Give each entry a **Requirement behaviour** dropdown. Default to **Required**. An unmet **Required** condition prevents equipping. **Recommended** allows equipping with a [penalty to be designed](IDEAS.md#penalties-for-unmet-recommendations). **Informational** gives advice without a penalty. Label unsupported behaviour clearly.
- [ ] In **Weapons → Requirements**, explain what each behaviour does both when equipping the weapon and if the character later stops meeting the requirement. Keep the character comparison in **Characters** and verify live changes in **Playtest**.
- [ ] Use Erik with 15 Strength, a ring granting 5 Strength and Frostbite requiring 20. Count the ring's bonus, exclude bonuses from Frostbite itself and verify Erik can equip it. Remove the ring and recheck eligibility when Strength falls to 15. Frostbite stays equipped in all three cases.
  - **Required** — Prevent use and show that Erik needs 5 more Strength.
  - **Recommended** — Allow use with the planned penalty. Show that the penalty is pending until the [penalty system](IDEAS.md#penalties-for-unmet-recommendations) is available.
  - **Informational** — Allow normal use and show the shortfall as advice only.
- [ ] Restore Erik's Strength to 20 with the ring or another eligible source. Verify that normal use resumes automatically, any shortfall penalty clears and the warning disappears without re-equipping Frostbite. The equipment system handles these consequences. The condition only reports whether Erik meets the requirement.
- [ ] In **Characters**, open the collapsed **Can this character equip the weapon?** preview for Erik and compare his values with the requirements. Try 13 Strength against a minimum of 15. Show what he lacks and whether it prevents equipping. Change the behaviour and check that only **Required** blocks him. Keep the preview separate from his saved equipment.

### Example of creating Frostbite

- [ ] In **Identity**, show a collapsible static preview that automatically fits the entire weapon. Show a placeholder and **Choose model** when no model is assigned. Let designers replace a model or restore the inherited one. Show the icon separately. Keep [interactive inspection](IDEAS.md#interactive-model-inspection) and [icon generation](IDEAS.md#generate-an-icon-from-a-model) for future discussion.

- [ ] Choose Great Axe and Mithril, enter Frostbite and save without changing any inherited values. When the type and material already meet the requirements, the designer should be able to stop here. Then add Frozen Cleave to this weapon alone.
- [ ] Try the following values before any fixed damage override. Keep the example separate from the trial with Frostbite's base damage fixed at 120.

| Property | Example value | Source |
| --- | --- | --- |
| Name | Frostbite | Entered here |
| Weapon type and material | Great Axe and Mithril | Selected here |
| Wielding | Two-handed | Inherited from Great Axe |
| Base damage | 96 | Calculated from 80 × 1.2 in this trial |
| Weight | 6 kg | Great Axe base weight × the default multiplier of 1.0 in this trial |
| Basic attacks | 3 | Inherited from Great Axe |
| Special skill | Frozen Cleave | Granted locally by linking the shared skill |
| Description | Empty | Optional |

### Accepting defaults and save warnings

- [ ] Mark suggested values **Needs review**. Offer **Accept default** per field and **Accept defaults** for a property group. Show which values will be accepted. Approve 6 kg directly without changing it to 6.1 kg and back. Keep the source and inheritance intact. Confirm acceptance survives reopening the editor.
- [ ] On save, distinguish missing requirements from unreviewed suggestions. Link each warning to its field. When both occur, list missing requirements first. Accepting defaults cannot resolve missing links. **Cancel** returns to the current draft with all edits intact.
- [ ] **Missing requirements** — Show “This weapon is missing 2 required properties.” List Basic attack and Compatible animation. Offer **Review properties**, **Save as draft** and **Cancel**. Reopen the draft, fix the two entries and verify the warnings clear. Keep incomplete content out of the published game.
- [ ] **Unreviewed defaults** — Show “This weapon type has 4 properties using suggested default values.” Offer **Review values**, **Accept defaults and save** and **Cancel**. Check that accepting the defaults on the type resolves those default warnings without confirming inherited values on individual items.
- [ ] **Complete item** — Show “All required properties are configured.” Try a summary of **18 inherited properties · 2 local changes**. Save without a confirmation prompt. Leave inherited values awaiting review until the creator uses **Confirm item**. Verify that empty optional fields, unused conditional groups and unchanged reviewed values produce no warnings.
- [ ] Enable NPC use on a weapon without compatible AI behaviour. Verify the editor explains the new requirement. Disable NPC use and confirm it clears. Repeat with ammunition on a ranged weapon. Before publishing, recheck all active requirements and leave the previous published version intact if any fail.

## Confirmation and review history

### Save, confirm and publish

| Operation | What it records | What stays separate |
| --- | --- | --- |
| Save | Store the current definition, even when unfinished. | Keep outstanding review markers and the current published version. |
| Confirm item | Record that the creator has reviewed the inherited values shown for this item. | Preserve inheritance, outstanding defaults, missing requirements and the published version. |
| [Publish](#individual-publishing) | Validate the selected definitions and make the approved content available to the game. | Keep unfinished drafts separate. If validation fails, retain the previous published version. |

- [ ] Give **Confirm item** its own button beside the review summary. Keep **Save** and **Cancel** available independently. Use the same review process for weapon and armour types, items, skills, traits, NPCs, behaviour profiles and other definitions with inherited values or defaults. Adapt the button label to the resource.
- [ ] Mark every inherited value awaiting confirmation. Use text or icons alongside colour. Clear the attention marker after review and keep the source visible in the field details or tooltip. Confirming an inherited value must never create a local override.
- [ ] Distinguish **Local** or **Selected** values from **Inherited**, **Default**, **Missing** and **Calculated** values. Show the inputs for a calculation. Flag missing mandatory values separately. If a parent supplies an unreviewed system default, keep its default warning visible even after the inherited entries are confirmed.

### Confirm Frostbite

- [ ] Use the following sample of fields to test the review summary. Count the four inherited entries shown here. In the full editor calculate the totals from the entire definition, including collapsed groups.

| Property | Value | Source or review indicator |
| --- | --- | --- |
| Name | Frostbite | Local |
| Weapon type | Great Axe | Selected |
| Material | Mithril | Selected |
| Weight | 6 kg | Inherited base weight from Great Axe, with a weight multiplier of 1.0 |
| Heavy Attack | Heavy Diagonal | Inherited |
| Stamina cost | 20 | Inherited |
| 3D model | Great Axe | Inherited |
| Base damage | 96 | Calculated from 80 × 1.2 |
| Gold value | 0 | Default awaiting approval |

- [ ] Choose **Confirm item**. Show “Frostbite has 4 inherited properties, 1 unreviewed default and 0 missing requirements. Confirming will mark the inherited values as reviewed. Future changes may require another review.” Offer **Review values**, **Confirm** and **Cancel**. Cancel should leave every marker unchanged.
- [ ] Confirm and reopen Frostbite. Only the gold value should still need attention in this example. Offer **Accept default** beside 0 gold. Preserve the value and its source when the creator accepts that the item is intentionally worthless. Test an intentional stamina cost of 0 as well. A forgotten suggestion should remain flagged and a missing calculation should be reported as unavailable.
- [ ] Keep default approval separate from item confirmation. Show the exact suggestions covered by a group approval. Neither approval can supply missing data. Check that saving a draft, closing and reopening it preserves both accepted and outstanding values.

### Review changed values and their history

- [ ] Have Paul confirm Frostbite at 6 kg. Then have Linus change Great Axe to 8 kg. In Game Lab, Frostbite should inherit 8 kg immediately and show **Needs review**. The game keeps 6 kg until the type change is published. Display **Weight · 6 kg → 8 kg · From Great Axe**, with **Review changes** and **Confirm changes**. Keep the approved gold value and unrelated inherited fields clear.
- [ ] Repeat with a local weight override on another axe. If its weight stays the same, leave its review intact. Check a change to a shared skill or material that affects several items. Reopen review only for affected values and show any resulting change to calculated values.
- [ ] Add a collapsible **Review history** section to the overview. Defer named attribution until [designer profiles](IDEAS.md#designer-profiles) can identify the user. With profiles, record who confirmed which values and when. Distinguish the reviewer from the contributor who changed the source. For example, show Paul's confirmation, Linus's later change to Great Axe with previous and current weight, and the next confirmation in chronological order. Verify history survives saving and reloading.
- [ ] Show review status in the resource list and the existing **Filters** dropdown. Let designers find **Draft** (saved, awaiting confirmation), **Confirmed** (reviewed and complete), **Needs review** (previously approved values changed), **Defaults remaining** (suggestions still awaiting approval) and **Incomplete** (required data missing). Allow multiple outstanding issues to be visible together. Confirming inherited values alone must never label an incomplete item **Confirmed**.
- [ ] Try Iron Great Axe and Steel Great Axe as confirmed items, Frostbite after the weight change, Executioner's Axe as a draft and Unfinished Warhammer with a missing requirement. Filter to items needing review, confirm the changed weight and check that Frostbite leaves that result once the change has been reviewed.

## 3D model library and attachment points

### Reuse a model or choose a predefined placeholder

- [ ] Add **Game Data → 3D Models** for weapons and armour. Give each model a permanent ID, a name, an asset reference, compatible equipment categories, measured dimensions, attachment points and a **Placeholder** checkbox. Allow imported rough models to be marked as placeholders too. Show a preview and list the types and items using the model before editing it.
- [ ] Start with a small library of predefined shapes. Check existing assets such as the great axe, sword, staff, shields, helm and cuirass for reuse. Fill gaps with simple models as needed. Leave procedural model generation for later. Allow the library to expand to consumables, quest items and environmental objects.
- [ ] In the type editor, choose a library model or leave it unassigned. On a weapon or armour piece offer **Inherit**, **Custom model**, **Choose placeholder** and **None**. Show the effective model, its source and whether it is temporary, including when a type supplies a placeholder. **None** explicitly clears the model for this item. **Restore inherited** follows the type again.

| Category | Suggested placeholders |
| --- | --- |
| Swords | Shortsword, longsword, greatsword |
| Axes | Hand axe, great axe |
| Blunt weapons | Mace, warhammer |
| Polearms | Spear, halberd |
| Ranged weapons | Bow, crossbow |
| Magic | Staff, wand |
| Shields | Round shield, large shield |
| Other | Dagger, torch |

### Attachment points and individual overrides

- [ ] Store the default attachment points on the model. Let the type adjust them for its family and the item override individual settings. Show the source and **Reset** beside each value. Changing one grip on an item should leave the shared model and other items untouched. Verify that updates to other inherited points still reach the item.
- [ ] Under **Model & Attachment**, put the property groups on the left and a rotatable, zoomable character preview on the right. Show named markers for the selected group. Drag or rotate a marker in the preview and fine-tune its position in centimetres and rotation in degrees. Include **Idle**, **Attack**, **Block**, **Draw** and **Sheathe** where available, plus **Reset**, **Save** and **Cancel**.
- [ ] **Grip points** — Set primary hand position and orientation. For a two-handed weapon, show the second hand and allowed sliding distance. Check that the hands stay on the handle through the entire attack.
- [ ] **Carrying positions** — Try back, left hip, right hip and a custom attachment. Adjust position and rotation. Preview drawing and sheathing to check for clipping through the body or other equipment.
- [ ] **Functional points and collision** — Show only relevant markers and areas, such as a weapon tip, cutting edge, hammer impact area, projectile origin or magic effect origin. Display the damaging areas separately from the handle. Check a bow's arrow origin and a staff's spell origin in the preview.
- [ ] Allow adjustments to overall scale, length, width and colour on a placeholder. Recalculate measurements and preview the matching grips and collision areas. Keep these saved model adjustments separate from temporary [Playtest reach experiments](#weapon-length-and-attack-reach). Continue to calculate reach from the resulting geometry and motion.

### Warhammer and frost hammer examples

- [ ] Assign the predefined Warhammer placeholder to a new two-handed type. Try a 140 cm total length, a 4 cm thick handle and a head 35 cm wide and 20 cm high. Measure the primary and secondary grips 20 cm and 65 cm from the bottom of the handle. Use the preview to check both hands and test contact against a dummy.
- [ ] Create a two-handed frost hammer using that type. Increase the placeholder length by 15% to 161 cm, move the secondary grip and choose light blue. Verify that a second hammer still measures 140 cm and uses the original grip and colour. Reset one adjustment at a time and confirm all other choices are preserved.
- [ ] In a separate trial, replace the original 140 cm placeholder with a finished Blender model. Preview the same animation side by side before accepting the change. Use the following sample measurements.

| Measurement | Placeholder | Finished model |
| --- | ---: | ---: |
| Total length | 140 cm | 145 cm |
| Primary grip | 20 cm | 20 cm |
| Secondary grip | 65 cm | 65 cm |
| Head width | 35 cm | 38 cm |

- [ ] Show “The new model is 5 cm longer. Review attachment points, collision and attack reach.” Flag missing attachment points and local adjustments that need checking on the replacement. Compare the swing and impact against the same target, recheck affected items and refresh any outdated animation measurements. Keep the original setup if the designer cancels.

### Saving, testing and publishing

- [ ] Allow drafts at every stage. With no model, keep data editing and tests that need no geometry available. Explain why grip, reach and contact checks are unavailable. With a placeholder, enable visual Playtest and allow development builds with a visible warning.
- [ ] Check the resolved model before publishing playable equipment. Accept an inherited or custom finished model with valid required attachments. Flag missing models and placeholders, including inherited ones, before a release build. Link directly to the setting that needs attention.

## Animation tab and navigation from Game Data

### Animation pools and shared animation selection

For the animation system discussion, distinguish the data a designer configures from the system that chooses a variation during play. See the [animation library ideas](IDEAS.md#animation-library).

- [ ] Give each animated skill a pool of one or more animation references. Keep a single choice simple. Allow skills that need no animation without an empty pool. Try configuring a pool directly and saving it for reuse.
- [ ] Inherit the skill's pool on its moveset assignment. Let the moveset or individual weapon override it. On Frostbite, turn off inheritance, preserve the current entries locally and restore the source without changing the original skill.
- [ ] Check whether an assignment has compatible animations for the weapon and slot. Show missing coverage separately from conditions that depend on the current fight.
- [ ] Design one shared animation selection system for attacks, defence, movement and reactions. Reuse condition evaluation and [shared random selection](selection_and_targeting.md#shared-random-selection). Discuss priorities, weights, repeat prevention and fallback rules for zero, one or several eligible variations.
- [ ] Preview Erik parrying with Frostbite. Try two eligible left-side parries weighted 70 and 30, one right-side parry and an unknown direction. Explain each choice and why other variations were excluded. Test overlapping conditions such as exhaustion.
- [ ] Keep combat outcomes, animation selection and Godot playback distinct. Check which variations affect timing, movement or collision. Verify that co-op clients agree on the chosen variation and hit sequence.

### Attack speed by animation phase

For the animation system discussion, extend [attack speed and handling](#attack-speed-and-handling) with these checks. Keep **Animation phase speeds** in **Animation**. Show the effective speeds for the selected attack alongside its original timings.

- [ ] Let modifiers target preparation, windup, acceleration, strike, follow-through and recovery independently. At ×1.0, each phase uses its original duration.
- [ ] Support one general attack speed modifier across all unlocked phases. Preview a general speed bonus and a windup penalty together. Show each source once.
- [ ] Allow a minimum and maximum playback speed for each phase. Try the suggested [combat examples](IDEAS.md#attack-speed-by-phase) before choosing limits.
- [ ] Let designers lock any phase against both general and phase-specific speed changes. Compare a locked and unlocked strike before deciding whether strike should start locked.
- [ ] Keep the original animation and its authored timings intact. Remove the modifiers and verify that the original timing returns.
- [ ] Keep collision checks, damage, stamina costs, cancellation, parries and combo windows aligned with animation progress. Apply and remove a slow during an attack. Verify that each intended hit and cost occurs once and that the other player sees the same timing.

### Five main tabs

- [ ] Open **Game Data** first. Use [Characters](#characters-and-template-inheritance) for NPCs, templates, builds, equipment and proficiency. Expand **Actions** into **Animation**, add **AI & Behaviour** for decision-making and keep **Playtest** for testing the result. Retire the separate **Combos** main tab once both of its tools have moved.
- [ ] Move **Action Design** to **Animation**. Compare the end of Heavy Diagonal with the start of Underhand in full screen. Scrub across the transition, check hand positions, foot placement and swing direction, and explain how the second swing carries the first swing's momentum. Compare with repeating a strike from the same side, which may need time to bring the axe back.
- [ ] Move **Chain Builder** to **Game Data**. Choose allowed follow-ups, requirements and benefits for each chain. Try allowing Heavy Attack → Underhand and giving the second strike a damage bonus. Open the pair in **Action Design** to review the transition. Verify that previewing a pair never unlocks a follow-up or changes its bonus.

### What to edit where

| Editor | What to change |
| --- | --- |
| Game Data | Skill names, descriptions, damage, stamina costs, traits, modifiers, statuses, application rules, moveset membership and the moveset assigned to a weapon or type |
| Animation | Clip assignments, variations, phase timing, cancellation windows, movement and turning by phase, active hit windows, collision during the action, transitions and the timing of visual and sound effects |

- [ ] Keep the animation summary in **Game Data** read-only. Link each row to **Animation** with **Open**. For Frozen Cleave, set frost damage and its application rules in Game Data. In Animation, line up axe contact, the frost particles and the impact sound. Check that changing the clip leaves damage, stamina cost and application rules intact.
- [ ] Distinguish a **Moveset** containing assigned skills from an **Animation Set** supplying shared poses and movement. Try a Great Axe and Warhammer with different attacks and the same Heavy Two-Handed animation set. Changing the shared idle pose should leave both movesets intact.

### Open the right selection

- [ ] Under **Game Data → Items → Item definitions → Weapons → Frostbite**, show **Animation & Moveset** with the following example links. Display the source and flag temporary or missing clips. Keep the selected item, filters, scroll position and unsaved draft when opening Animation and returning with **Back to item**.

| Open from Frostbite | Initial selection in Animation |
| --- | --- |
| Moveset | Standard Great Axe, with all assigned actions visible |
| Animation set | Heavy Two-Handed, with its stance and movement clips |
| Light Attack | Horizontal Swing |
| Heavy Attack | Heavy Diagonal with Explosive Diagonal selected |
| Frozen Cleave | Heavy Diagonal marked as a placeholder for this skill |
| Block | Raised Guard |
| Parry | Deflection |

- [ ] Open **Heavy Attack**. Show **Editing Frostbite → Heavy Attack** above the preview. Start with only Heavy Diagonal in the left list. Offer **Standard** and **Explosive Diagonal** in a variation dropdown. Hide the dropdown for a single version such as Heavy Overhead. Opening a skill without an animation should still target that skill and offer **Show compatible**.
- [ ] Open **Standard Great Axe**. Start with **Selected moveset** and group Light Attack, Heavy Attack and Shaft Bash under Melee, Block and Parry under Defence, and Draw and Sheathe under Utility when assigned. Keep the moveset visible while switching actions. Opening a shared moveset directly should identify it by name. Opening it through Frostbite should retain the item as the default editing scope.

### Animation categories and filters

| Category | Examples |
| --- | --- |
| Melee | Slash, thrust, overhead attack, kick |
| Ranged | Draw a bow, aim, fire, reload |
| Magic | Cast, channel, release a spell |
| Defence | Block, parry, dodge, counterattack |
| Movement | Walk, run, strafe, jump, swim |
| Utility | Draw a weapon, sheathe it, drink a potion, interact |
| Reactions | Stagger, interruption, knockdown, death |
| Idle & Stances | Relaxed stance, combat stance, weapon-specific poses |

- [ ] Put the searchable list on the left, character preview and timeline in the centre and settings on the right. Keep **Collision**, **Visual effects** and **Sound** inside each relevant action. Try a sword's active edge during a swing and a fireball's release point during casting. Preserve playback controls, **Extend**, **Full screen**, explanations, default values, **Reset**, **Save** and **Cancel**.
- [ ] Offer **Show → Selected skill / Selected moveset / Selected weapon / Compatible animations / All animations**. Choose the initial filter from the entry point. Add **Show compatible** and **Show all** shortcuts plus search and filters for weapon type, category, skeleton compatibility and placeholder status. Let designers return to the original selection in one step.
- [ ] Keep browsing separate from editing. From Frostbite's Heavy Attack, widen the list, preview an alternative and return. Verify that browsing leaves the target, assignment and editing scope unchanged. Require an explicit selection to assign a different clip, then **Save** to keep it. **Cancel** restores the previous assignment.

### Editing scope and shared changes

- [ ] Keep **Editing scope** visible. From Frostbite's Heavy Attack offer **Frostbite only** by default, **Great Axe weapon type**, **Shared Heavy Attack skill** and **Original animation**. Explain who will receive each change. When opening a shared skill directly from Game Data, show the shared skill as the target and provide **Back to skill**.
- [ ] Switch Frostbite alone from Standard to Explosive Diagonal. Verify that Iron Great Axe still uses Standard, unrelated inherited settings still update and **Restore inherited** removes only Frostbite's variation choice. Compare with changing the Great Axe type and check that local exceptions remain intact.
- [ ] Before saving a shared edit, list affected users and preserved overrides. For example, “This animation is used by 14 weapons and 6 skills. Changes will affect everyone who inherits these settings.” Calculate the counts from actual links. Verify that cancelling leaves the shared animation and every user unchanged.

## AI & Behaviour editor and reusable profiles

### Open behaviour from Game Data

- [ ] Give **AI & Behaviour** its own main tab. In Game Data, show a read-only behaviour summary and **Open behaviour editor** on the relevant definition. Open the selected source directly, show the editing scope and offer **Back to item** or **Back to skill**. Preserve the draft, selection and filters on return.
- [ ] Try **Game Data → Items → Base types → Weapon types → Great Axe**. Show the Heavy Two-Handed behaviour profile, a preferred distance of 1.8–2.4 m, a preference for heavy attacks and sweeping attacks against groups. Open the editor with Great Axe selected. Keep the behaviour profile separate from an animation set with the same name.
- [ ] In **Overview**, select an NPC and inspect its combined behaviour. Show the source of each rule, why it is active or unavailable and a link to edit that source. Keep personality separate from proficiency. Test a reckless master swordsman who takes risks while still timing parries and managing stamina well.

| Subtab | What to inspect or edit |
| --- | --- |
| Overview | Combined behaviour, sources and active overrides |
| Combat | Aggression, positioning, attack selection and defence |
| Movement | Pursuit, retreat, strafing and preferred distance |
| Awareness | Vision, hearing, detection and threat assessment |
| Social | Responses to players, allies, enemies and crimes |
| Routines | Patrols, work, sleep and wandering |
| Personality | Courage, caution, aggression and individual variation |
| Coordination | Teamwork, protecting allies and group tactics |

### Reusable profiles and sources

- [ ] Create, assign, inherit and duplicate reusable behaviour profiles. Try Cautious Melee Fighter, Aggressive Melee Fighter, Defensive Shield Fighter, Ranged Skirmisher, Protective Healer, Cowardly Civilian and Territorial Animal. Allow a single local rule without requiring a new profile.
- [ ] Show **Inherited behaviour** and **Local behaviour**. Offer **Add behaviour**, **Link existing behaviour**, **Override**, **Disable** and **Restore inherited**. Default to the source the designer opened. For Frostbite, offer **Frostbite only**, **Great Axe weapon type** and **Shared behaviour profile**. Preview affected users before saving a shared change.
- [ ] Build an Orc Berserker with a great axe. Let Orc increase aggression, Berserker encourage risk at low health, Great Axe suggest distance and sweeping attacks, Master proficiency improve timing and selection, Reckless reduce retreat and the individual NPC protect a particular ally. Change one source at a time and inspect the difference.
- [ ] Let each source contribute rules while relevant. Try a trait that favours structurally damaged targets, heavy armour that encourages blocking when available and a healing potion used below 30% health. Remove the source and verify that unrelated rules remain. Behaviour can suggest using an available skill. It cannot grant the skill or bypass its requirements.

### Create an item rule on Frostbite

- [ ] In **Game Data → Items → Item definitions → Weapons → Frostbite**, show Great Axe as inherited behaviour with no additions or overrides. Open **AI & Behaviour** to see inherited rules for maintaining distance, sweeping groups, using heavy attacks against vulnerable opponents and avoiding attacks at low stamina.
- [ ] Choose **Add behaviour**. Offer **Action** to propose a move such as Frozen Cleave, **Preference** to favour an existing option such as attacking frozen enemies, and **Restriction** to forbid a choice such as using fire attacks against fire-immune targets. Reuse existing properties, stats, statuses, tags and conditions.
- [ ] Name the rule **Freeze vulnerable opponents**. Choose **Combat → Action → Use skill → Frozen Cleave**. Try High priority, 80% chance and a 10-second behaviour cooldown. Keep these separate from the skill's own cooldown, resource cost and chance to apply Frozen.

| Target | Condition | Value |
| --- | --- | --- |
| Enemy | Health below | 50% |
| Enemy | Does not have status | Frozen |
| Self | Stamina above | 40% |
| Enemy | Within range of | Frozen Cleave |

- [ ] Provide **Add condition**, **Save as reusable behaviour** (off by default), **Save** and **Cancel**. Generate a readable summary such as “When an enemy in range has less than half health and is not frozen, consider Frozen Cleave if your stamina is above 40%.” Show chance and cooldown beside it.
- [ ] Verify the rule stays on Frostbite alone. Promote it to a reusable rule and replace the local entry with a link. Confirm that it runs once. Disable and restore an inherited rule without changing other axes. Unequip Frostbite and check that its item rule disappears even if the NPC knows Frozen Cleave independently.

### Teach a skill how to be used

- [ ] Open **Game Data → Skills → Greater Heal → Open behaviour editor**. Keep the 150 health restored, 40 mana cost and 15-second cooldown in Game Data. In AI & Behaviour, prefer an injured ally below 40% health, enable **Avoid overhealing** and set High priority.
- [ ] Grant Greater Heal through a class, weapon, proficiency reward and another independent source in separate trials. Check that the same guidance follows the skill. Verify that insufficient mana, an active cooldown or losing the last grant prevents use. Try a group preference on Frozen Cleave alongside Frostbite's item rule and inspect both contributions to the same action.
- [ ] Try **Heavy Attack** against a staggered opponent in range with stamina above 40%, High priority, 85% chance and a 3-second behaviour cooldown. For a civilian attacked by a player, try **Flee towards nearest guard** with 100% chance. Show which conditions passed and whether a valid destination exists.

### Scenario preview and Playtest

- [ ] Set health to 30%, stamina to 65%, enemy distance to 2.1 m, enemy status to Exposed and nearby allies to two. Offer **Simulate decision**, **Run 100 simulations** and **Open in Playtest**. Show why each option was considered or rejected. Distinguish a rule's configured chance from how often an action was actually selected.
- [ ] Example results from 100 trials might show 65 heavy attacks, 20 light attacks, 10 blocks and 5 retreats. Calculate results from the trials. Compare with the behaviour monitor and event history in Playtest using the same starting conditions.
- [ ] Prepare a competing-behaviours trial where all four choices are possible. Give the NPC low health, a wounded ally, an exposed opponent and three enemies in reach of Frozen Cleave. Compare healing the ally, exploiting Exposed, retreating and striking the group. Use the [competing behaviours trial](#competing-behaviours-and-weighted-decisions) below to check how each choice is made.

## Competing behaviours and weighted decisions

Use **AI & Behaviour** to test a scoring system (utility AI). Priorities decide which choices can compete. Scores describe how useful each choice is right now. Decision variation controls how close an alternative must be to the best score to get a chance. Treat all numbers below as starting values for Playtest.

### Check availability and priority first

- [ ] In the Orc Berserker trial, allow healing an injured ally with enough mana, exploiting an Exposed enemy in range, retreating along a clear route and using Frozen Cleave against three nearby enemies. Set stamina high enough for Frozen Cleave but too low for Heavy Attack. Reject Heavy Attack for insufficient stamina and Parry because no attack is incoming. Show the reason beside each rejected action.
- [ ] Check restrictions, targets, costs, cooldowns and whether the current action allows the requested transition. Group eligible actions by priority. Use the highest available category and compare candidates within it. Show when an unavailable higher priority leaves a lower category free to act.

| Priority category | How to use it | Example to test |
| --- | --- | --- |
| Normal | Compare ordinary choices using scores and variation. | Attack, heal or reposition. |
| Urgent | Take precedence over Normal while the emergency applies. | Avoid a lethal strike, protect a quest character or flee when morale breaks. |
| Forced | Use sparingly. Act as soon as the game rules allow it. | Escape a burning building. |

- [ ] Keep priority category separate from the numeric base score. A strong preference for healing can still compete with other Normal actions. Verify that even Forced behaviour respects physical limits, cancellation windows and the same combat costs as a player.

### Score the Orc Berserker's choices

- [ ] Put the four available options in Normal for this comparison. Add the situational adjustments to each base score, then show how class and personality change the decision. List each contribution once and let the designer open its source. Use the same starting conditions for a protective knight and test whether a stronger preference for protecting allies makes healing more likely.

| Action | Base | Situation | Before class and personality | Berserker | Reckless | Final score |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Heal ally | 50 | +35 | 85 | −20 | 0 | 65 |
| Exploit Exposed | 60 | +30 | 90 | +15 | +10 | 115 |
| Retreat | 40 | +40 | 80 | −20 | −30 | 30 |
| Frozen Cleave | 50 | +45 | 95 | +15 | +10 | 120 |

### Controlled randomness

- [ ] Explain **Decision variation** as “Increase this to let the NPC consider more alternatives. Lower it to favour the best-scoring choices.” At 20% variation the minimum score is 120 × (1 − 0.20) = 96. Keep Frozen Cleave at 120 and Exploit Exposed at 115. Exclude Heal ally at 65 and Retreat at 30.
- [ ] Weight the remaining choices by their scores. In this example Frozen Cleave has 120 / 235 ≈ 51.1% and Exploit Exposed has 115 / 235 ≈ 48.9%. Show these chances alongside observed counts from repeated trials. They apply when both choices are eligible. Keep any earlier rule chance, such as Frostbite's 80%, visible separately. Set rule chances to 100% to isolate the weighted choice in this trial.
- [ ] Compare 0% variation with 20%, then widen the range enough to admit healing. Check the exact cutoff, tied leaders, a single viable action, no available actions and no positive weights. Explain the fallback in the preview and avoid dividing by zero. Repeat a decision with the same random seed to reproduce it.

### Decision quality and timing

- [ ] Let general decision-making ability affect tactical choices and weapon proficiency improve decisions involving that weapon. Keep personality independent. Compare a reckless master and a cautious novice with the same equipment. Test the following presets separately from reaction time and animation timing.

| Decision-making ability | Variation | Reassess every |
| --- | ---: | ---: |
| Poor | 50% | 1.0 s |
| Average | 30% | 0.6 s |
| Skilled | 20% | 0.4 s |
| Exceptional | 10% | 0.2 s |

### Configure and test Frozen Cleave

- [ ] In **AI & Behaviour → Combat → Frozen Cleave**, choose Normal and base score 50. Provide **Add adjustment** using existing conditions and modifiers. Show the target, condition, signed change, source and running total. Explain that both enemy-count bonuses apply at three enemies, giving +45 before class and personality.

| Condition | Score adjustment |
| --- | ---: |
| At least two enemies in reach | +20 |
| At least three enemies in reach | +25 |
| Target already Frozen | −40 |
| Target vulnerable to frost | +30 |
| Own stamina below 30% | −20 |

- [ ] Test these adjustments separately from Frostbite's stricter item rule. If that rule requires an unfrozen target and more than 40% stamina, explain why the Frozen and low-stamina penalties cannot affect that rule. Compare excluding an option with simply making it less attractive.
- [ ] Under **Advanced**, try a 2-second decision cooldown and **Allow interruption** enabled. Explain what can trigger reconsideration. Keep the decision cooldown distinct from the example item's 10-second behaviour cooldown and the skill's own cooldown. Offer **Simulate decision**, **Save** and **Cancel**.
- [ ] In Playtest, watch for rapid switching between attacking, retreating and attacking again. Compare a skilled fighter who spots danger in time to cancel with a novice who recognises it too late. Log the preferred response and whether the current phase permits it. Use the same cancellation rules as players and keep involuntary interruption from incoming hits separate.

## AI commitment, reaction time and personality

- [ ] In **AI & Behaviour → Decision Making → Commitment**, distinguish three questions. **Decision commitment** asks whether the NPC wants to change its plan. **Reaction time** determines when it can respond to something it noticed. **Physical commitment** checks whether the current animation allows the intended move at that moment. Link to the cancellation settings in **Animation**.
- [ ] Show the source, default, current value and a plain-language explanation for each setting. Offer **Reset**, **Save** and **Cancel**. Use the following values as Playtest starting points.

| Setting | Example | What to test |
| --- | ---: | --- |
| Commitment bonus | 25 points | Give the current action a temporary advantage over alternatives. |
| Minimum commitment | 0.3 s | Give a plan time to start before switching for an ordinary reason. |
| Bonus decay time | 1.5 s | Gradually reduce the advantage so a better plan can take over. |
| Target commitment | 30 points | Make the NPC less likely to switch targets over a small difference. |
| Base reaction time | 350 ms | Delay the response to a noticed threat. |
| Reaction variation | ±15% | Try slightly earlier and later reactions to the same cue. |
| Reassessment interval | 400 ms | Set how often the NPC reviews its plan under ordinary conditions. |

### Staying with a plan or switching targets

- [ ] Isolate the 25-point action bonus by turning off target commitment and decision variation. While approaching player A, compare continuing at 80 + 25 = 105, switching to player B at 90 and retreating at 40. Keep attacking A. Now give B the Exposed status and raise the score to 130. After minimum commitment, check that the NPC wants to switch and verify whether the move is physically possible.
- [ ] Repeat with the bonus decaying, then enable target commitment separately. Show both adjustments in the score breakdown. Check that the NPC can change tactics against the same target without accidentally losing its preference for that target.
- [ ] Provide separate switches for reconsidering when threatened, when the target becomes invalid and when an ally is endangered. Let urgent behaviour override ordinary decision commitment. A vanished target should stop being eligible immediately. Recheck the intended response after the reaction delay and respect the current cancellation rules even in an emergency.

### Physical commitment and reaction time

- [ ] Test Heavy Attack with a sample setup that allows Dodge or Parry in preparation, selected defensive actions in early windup, fewer options in late windup, no voluntary cancellation during the active swing and a return of defensive options in recovery. Use the actual skill's phase and cancellation settings for every trial. Check the same action, direction, costs and timing for the player and the sparring partner.
- [ ] Start an attack that will connect 600 ms after the NPC detects it. For this comparison, disable reaction variation and allow the threat to prompt immediate reconsideration. Measure time left to begin the response. Check whether the required cancellation window is still open and whether the defence can become active before impact.

| Opponent | Reaction time | Time remaining before contact |
| --- | ---: | ---: |
| Inexperienced recruit | 500 ms | 100 ms |
| Regular soldier | 350 ms | 250 ms |
| Veteran knight | 220 ms | 380 ms |
| Master swordsman | 150 ms | 450 ms |

- [ ] Repeat with variation enabled. Show detection, reaction and the next routine review separately on the timeline. Check whether a skilled opponent can cancel in time while a slower opponent has to finish the swing. Keep voluntary cancellation separate from an incoming hit interrupting the attack.

### Personality and commitment

| Personality | Behaviour to compare |
| --- | --- |
| Reckless | Finish a risky attack more often. |
| Cautious | Abandon an unsafe attack more readily. |
| Stubborn | Keep pursuing the same target. |
| Disciplined | Stay focused on an assigned objective. |
| Protective | Break off an attack to help an endangered ally. |
| Cowardly | Give up the fight sooner when threatened. |

- [ ] Compare a stubborn master swordsman who sees danger early and deliberately continues with a recruit who wants to parry but reacts too late. Keep the incoming attack identical. In **Playtest → Behaviour monitor**, explain whether the NPC preferred to continue, reacted too late or was physically unable to change actions.

### Behaviour monitor example

| Time in seconds | Event |
| ---: | --- |
| 12.10 | Heavy Attack selected. |
| 12.35 | Incoming attack detected. |
| 12.57 | Reaction completed after 220 ms. Parry preferred. |
| 12.57 | Parry cancellation window already closed. Heavy Attack continues. |
| 12.82 | Hit received. The impact interrupts Heavy Attack. |

- [ ] Add a comparison scenario for deciding whether to take a hit. An armoured Berserker is about to land a heavy blow when a player threatens a light dagger strike. Compare with an agile fighter. Inspect estimated incoming damage, structural damage, interruption risk, remaining health, the likely benefit of finishing the attack, personality and experience. Try a feint and a teammate's follow-up. Leave the risk calculation open for discussion.

## Characters and template inheritance

- [ ] Bring the Game NPC catalogue and character templates together in **Characters**. Preserve existing identities and links. Support combatants, merchants, animals, monsters, demons, other NPCs, player templates and test builds in the same workspace.
- [ ] Filter by kind, race or species, combat role, faction and disposition. Try Combat and Demon together. Keep friendly, neutral and hostile relationships independent of species. Verify that a wolf can be a companion, a neutral animal or an enemy.
- [ ] Create a template from scratch or inherit from another template. Create individual characters from templates. Reuse existing inheritance, source links, local overrides and resets. Try **Troll → Frost Troll → Hrimnir**. Change the shared base health, override only Hrimnir’s weapon, then restore the inherited weapon. Check that the health change reaches both and the weapon override never changes other trolls.
- [ ] Configure identity, appearance, stats, optional class, progression, proficiency, equipment, loadout, skills, traits, AI, perception, animations, dialogue, loot pools and tags where applicable. Hide irrelevant sections on a deer. Assign shared definitions here and follow their links to edit them in **Game Data**, **AI & Behaviour** or **Animation**. Preserve the character draft on return.
- [ ] Check [equipment eligibility](#weapon-equip-requirements) in **Characters**. Send the selected character and loadout to **Playtest** for attack previews. Try Erik with the Iron Great Axe and verify that changing the test setup leaves the saved character and weapon untouched.

## Game Data categories, layout and filters

### Left menu

#### RPG-243 shared Library

- [x] **1. Register categories.** Keep a [single catalogue](library_catalog.gd) with stable saved kinds, one placement per category and valid related links. Keep guides and catalogues outside saved definitions. Preserve existing entries, UUIDs, references and specialist forms.
- [x] **2. Organise the Library.** Start with Core and Items open. Fold Base types and Item definitions independently and remember their state when Items closes. Keep every other section reachable. Group Tags, Groups and Selections under Organisation & Targeting. Retain Movesets, Skill pools, Stat sets and Resource pools while their designs are reviewed.
- [x] **3. Explain a category.** Start with purpose and a labelled example. For Core and Items, explain when to use it, show how to build the example and offer comparisons, compatible users and related guides. Distinguish what can be edited from what works in gameplay. Keep About read-only while editing. Verify that opening another guide preserves a changed value and the current section.
- [x] **4. Respect availability.** Hide planned categories by default. Allow an independent switch for development labels. Keep planned pages informational even with labels hidden. Explain partial support and entries under review. Show the Modifiers catalogue with operations, ranges, targeting and damage calculations. Create local modifiers on their owners. Keep the formula template browser available.
- [x] **5. Share the navigation.** Apply the [panel checks](#navigation-panels-across-game-lab). Wait for an explicit choice, explain empty lists, preserve search and scroll per category, keep sections when switching entries and respect both pins. Verify reference links, Characters and the return path. Protect pending edits before switching. Keep editing, saving and publishing separate.
- [x] **6. Check the real interface.** Run the [all-category walkthrough](../../tests/game_lab_navigation.gd) and [weapon walkthrough](../../tests/game_lab_weapon_navigation.gd) with isolated data and at 1280 × 720. Check both panels pinned, keyboard-accessible controls, disabled actions and the unchanged draft snapshot after browsing. Run Game Lab, game data and smoke regressions.
- [ ] Revisit [Library search and favourites](IDEAS.md#library-search-and-favourites) as the number of definitions grows. Review specialised editor layouts individually during completion checks.

#### Earlier long-term category sketch

The following table records possible future content. The [current Library](README.md#navigation-panels) supersedes its proposed menu structure.

- [x] Highlight the selected category and allow scrolling. Keep the Library focused on categories. Search and filter in the entry list.
- [ ] Reassess the remaining categories as their systems are designed. Keep each definition independent of the selected character.

| Group | Category | Examples |
| --- | --- | --- |
| Core | Types | Weapon types, armour types, accessory types, consumable types, ammunition types |
| Core | Materials | Iron, steel, mithril, leather, wood |
| Core | Stats | Attributes, combat stats, resistances, stat sets, resource pools |
| Core | Traits | Functional traits and their configurable parameters |
| Core | Tags | Shared classifications |
| Core | Character foundations | Races, species, classes, subclasses, factions and relationships |
| Content | Equipment | Weapons, armour, accessories, shields |
| Content | Items | Consumables, ammunition, crafting ingredients, quest items |
| Content | Skills | Active and passive skills |
| Content | Loot pools | Shared loot tables for characters and containers |
| Content | Environment | Interactive objects, surface types, environmental hazards |
| Systems | Effects | Effects, statuses, modifiers |
| Systems | Logic | Conditions, triggers, requirements |
| Systems | Combat | Movesets, Chain Builder, combat rules |
| Systems | Progression | Proficiency profiles, [skill rewards](#shared-random-selection), levelling |
| Systems | Calculations | Formulas, calculation profiles, stacking groups, limits, diminishing returns |
| Systems | Economy | Currencies, valuation, merchant rules |
| Assets | 3D Models | Model library, placeholders, attachment points |
| Assets | Icons | Inventory, skill and status icons |
| Assets | Audio | Sound effects and sound collections |
| Assets | Visual effects | Particles, magical effects and impact effects |

- [ ] Edit shared character foundations and loot pools in **Game Data**. Create and edit NPCs and their templates in [Characters](#characters-and-template-inheritance). Verify that selecting a different character leaves Game Data values unchanged.
- [ ] Find Great Axe under **Items → Base types → Weapon types** and Frostbite under **Items → Item definitions → Weapons**. When creating a weapon, allow a missing type or material to be created inline. Return to the draft with the new definition selected and verify it appears under Base types or **Core → Materials**. Check Frozen under **Core → Statuses** once supported.
- [ ] Keep animation editing in **Animation**, behaviour profiles, personality, strategy and perception in **AI & Behaviour**, and temporary experiments in **Playtest**. Preserve links from the relevant Game Data definitions to those editors.

### Keep users in their current editing context

- [x] In weapon modifier rows, show the name, current value and who or what it affects. Keep names and targets as plain text. Show who provides the modifier and how it works inside Edit or Details. Use **Shared definitions** for deliberate navigation.
- [ ] Review the other Game Lab editors. Put relevant information where the user is working. Avoid turning names and sources into navigation buttons by default. Group intentional navigation separately and preserve the draft and return position.

### Names and editable lists

Apply both principles across Game Lab wherever values can vary by assignment.

- [x] **Keep names independent of values.** Suggest a descriptive name from the target and operation. Allow a custom name. Show the current signed amount and unit separately, using the effective assignment. Keep the source identity stable when names or amounts change. Implemented for weapon modifiers.
- [x] **Show compact rows until someone chooses Edit.** Show the name, value, target, modified state and locks. Keep source information in the expanded row. Expand new assignments automatically. Confirm applies the row to the draft and collapses it. Cancel leaves the previous assignment intact. Restore inherited is selective. Save remains the final draft action. Implemented in Modifiers and the modifier rows in Traits.
- [ ] Review other Game Lab lists for the same patterns during the interface audit. Check names, signed units, inherited values, custom names, locks, keyboard use and cancellation.

### Local edits and shared definitions

Apply this principle across Game Lab wherever an editor can change more than one definition.

- [x] Weapon editor. Keep the current scope visible while scrolling, following links and returning to a draft. Use words and the owner’s name as well as colour. Green identifies changes to the current weapon. Amber identifies shared changes, including entries stored inside a shared definition.
- [x] Keep everyday changes and resets together. Put shared definitions in a separate section, closed by default. Opening a link shows a read-only inspection. Require a deliberate edit action with the definition name, linked count and examples before editing an existing shared definition. Returning to inspection must restore read-only mode.
- [x] Explain overrides, local copies, variants, replacement, restoring inheritance and shared edits in plain language next to the relevant choices. Say what changes, who else may be affected and whether future changes are inherited.
- [x] Preserve the original draft and return path. Keep pending shared changes visible after returning. Save or discard the whole draft together.
- [x] Local editing is the default in the weapon editor. Wherever a value is shown for editing, write to the same assignment on the current owner. Editing or restoring it in any window must update the others, the calculation and the saved draft. Keep separate grants of the same definition independent.
- [x] Expose only numbers the creator allows. Show the inherited value, current value and changed state. Restore one value at a time, including automatically when the inherited number is entered. Keep the target, operation, trigger and conditions on the source. Keep overview screens read-only.
- [ ] Apply this principle across Game Lab. Test direct, inherited and trait-provided assignments, changes from both windows, variant creation, save, reopen and cancel.
- [ ] Check the same safeguards in other editors during the interface review. Reuse the wording and behaviour where appropriate, keeping controls specific to the task.

### Following links between editors

- [ ] **Hover** over a linked name to see a short explanation of the entity and its role here. Offer the same information on keyboard focus.
- [ ] **Click** the name to open that entity in its dedicated editor. Show the path in breadcrumbs. Try **Weapons › Frostbite › Ice Nova › Apply Chilled › Chilled**. Each link should open the definition already referenced by the previous editor.
- [ ] **Back** returns to the previous editor with its selection, filters, scroll position, expanded sections and unsaved edits intact. Follow the example path and return one step at a time. Verify that navigation alone never saves or discards a draft.

### Three-panel layout

- [ ] On the left, expand **Content → Equipment** and select **Weapons**. In the centre, show the category name, a persistent search field for that category, one **Filters** button, **+ New** and the scrollable list. Try Iron Great Axe, Steel Great Axe, Frostbite and Executioner's Axe. Keep individual weapon types out of the navigation tree.
- [ ] Select Frostbite and show a compact overview on the right. Try its name, 3D preview, Great Axe type, Mithril material, 6 kg weight, **Edit** and **Duplicate**. Switch to Steel Great Axe and verify the preview and both actions follow the selection. Keep the final overview contents open for review.
- [ ] Check the empty list and no-results cases. Clear the previous selection and overview when that item is no longer visible. Keep **+ New** available in an empty category and make it easy to clear filters or search when nothing matches.

### One Filters dropdown

Reuse the [shared search and filtering behaviour](#search-and-filter-weapon-effects) where appropriate. Keep category filters separate from filters inside a selected item.

- [ ] Open **Filters** in a floating panel above the list. Keep the navigation and list in place. In **Filter weapons**, start Wielding, Combat method, Weapon type, Material and Rarity at **All**. Include checkboxes for **Missing model**, **Missing animations** and **Incomplete definitions**. Put **Reset** and **Apply** at the bottom.
- [ ] Choose **Great Axe**, **Mithril** and **Missing model**, then apply. Show only weapons matching all three criteria and label the closed button **Filters (3)**. Keep search visible. Try searching for Frostbite within those results. Keep filter controls and individual filter labels inside the dropdown.
- [ ] Reopen the dropdown to inspect or adjust the selection. Let **Reset** restore the panel defaults and **Apply** update the list. Provide a small **×** beside the closed button to clear all active filters in one step. Keep the separately entered search text intact.
- [ ] Remember applied filters separately for each category during the session. Switch from Weapons to Armour, filter by Chest and Plate, then return to Weapons. Verify that **Filters (3)** and the previous weapon results return without armour criteria leaking into the list.
- [ ] Adapt the dropdown to the selected category. Try the examples below and keep choices inside the dropdown even when a category has only two filters.

| Category | Example filters |
| --- | --- |
| Weapon types | Wielding, combat method |
| Armour | Slot, armour type, material |
| Skills | Active or passive, category, compatible weapon type |
| Traits | Category, compatible resources |
| Statuses | Beneficial or harmful, category |
| Materials | Material category, compatible equipment |
| 3D Models | Category, compatibility, placeholder status |

## Final team review

- [ ] **Review every Game Lab interface for consistency.** Include screens added after [Phase 4](#phase-4--interface-and-creation). Compare how the same task works across screens. Reuse the same layout, labels, controls and behaviour wherever the task is the same. Record which differences serve a specific need and which should be brought into line.
- [ ] **Review and revise the override and priority rules together.** Walk through Erik wielding Frostbite while a ring, an aura, an activated ability and a curse compete to set the same base damage. Decide when the strongest value wins, whether negative effects always take priority, and when a forced override can take over. Check ties and what returns when an effect expires. Record the team's decisions before revising the [Step 11 rules](README.md#stat-calculations-rpg-158) and their tests.
- [ ] **Review the formula library after the gameplay systems are in place.** Research useful calculations for actual design tasks, check what Godot and shared gameplay code already cover, and keep a small set of worthwhile templates. Give each a purpose, when to use it, invented starting values, a worked example and an optional explanation. Verify the results against the supported gameplay paths.
