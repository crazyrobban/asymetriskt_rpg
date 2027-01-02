# Modifier editor scope review

**RPG-205 editor completion.** See the [verified workflows](refinement_checklist.md#rpg-205-modifier-workflows). The [value editor](numerical_value_editor.gd) keeps unfinished methods in the open edit. Only the confirmed method belongs to the owner. Example inputs and removal history stay temporary. A saved disabled entry retains its identity and settings. The [calculation report](../../game_data/modifier_report.gd) compares damage by type even when the total stays the same.

**RPG-171 implementation.** The [walkthrough](README.md#change-a-modifier-on-one-weapon) covers local editing. [Acceptance checks](refinement_checklist.md#modifier-editor-acceptance-checks) distinguish verified editor behaviour from follow-on work. Trait activation, timed statuses, combat integration and multiplayer permissions remain with their owning systems.

## Designer control and compatibility

The [redesign walkthrough](README.md#review-a-change-before-confirming) and [acceptance checklist](refinement_checklist.md#rpg-171-modifier-redesign) extend the original decisions below. The two editor surfaces reuse Godot controls, the [targeting service](../../game_data/modifier_targets.gd), [selection evaluator](../../game_data/selection_rules.gd), [inspection data](../../game_data/definition_inspection.gd) and [calculation report](../../game_data/modifier_report.gd). A manual group stores UUIDs. Selection rules resolve membership. Stacking rules own numerical limits. Each consuming system supplies the active gameplay context.

Opening an older modifier keeps its saved targeting. Amount edits on untargeted definitions preserve the legacy fields. Converting one to explicit targeting requires a deliberate opt-in. The comparison uses the same temporary stat inputs in both snapshots. The stat graph owns parameter bindings and cycle checks. The editor reads applied changes from calculation rows and damage portions. No temporary inputs, inspection paths or comparison state are saved.

## Implementation boundaries

Godot supplies the controls, focus, scrolling, resource storage and optional random stream. The [modifier rules](../../game_data/modifier_rules.gd) discover properties, validate numerical choices and apply compatible stacking groups. The [stat graph](../../game_data/stat_graph.gd) resolves dependencies. The [damage report](../../game_data/damage_parts.gd) keeps the starting amounts separate from transfers. The full owner form and inline card use the same staged edit. Temporary examples, rolls and decisions about incoming conversions stay outside saved definitions.

The clean start preserves the internal modifier type for embedded data and earlier files. New modifiers have no condition fields in the interface. An inactive damage adjustment can publish, while a circular calculation or a selection with an activation condition blocks release. A direct modifier can add fixed or ranged points of any individual damage type. Conversion and gain can introduce a destination type. They read the starting amounts once. Subtraction needs a starting amount. Percentages can also act on converted or gained damage.

The [checks](../../tests/game_lab_modifiers.gd) use independent drafts and an isolated release. A roll requires a consumer-supplied random stream. The static report evaluates range endpoints. It does not estimate probability distributions or search for interior extrema of arbitrary formulas. Step 15 owns the activation of conditional groups. Event timing, resistance checks and player consent need their corresponding gameplay consumers.

## Architectural rule

A modifier is a numerical operation owned by an entity. Generate the available choices from compatible properties, stats, damage types, supported operations and the owner’s context. An empty modifier library must still allow full creation. For example, defining a modifiable **Corruption resistance** stat for characters should make it available under **Wielder** without creating an “Increased corruption resistance” record or writing a dedicated editor.

Keep operation definitions, input types, units, bounds, target compatibility and calculation rules independent of completed entries. Use one numerical value editor and one calculation path wherever these operations are supported. Adding a new kind of operation can require code. Adding another compatible stat to an existing operation should require data alone.

## Editor decisions

| Decision | Agreed behaviour |
|---|---|
| 1. Ownership | [Manage each grant independently](README.md#inherited-modifiers-and-traits). Edit, duplicate or remove a local modifier. Disable or re-enable a whole inherited modifier or trait by source. Re-enabling uses current source values and keeps local additions. No replacement action. Keep base property overrides separate. |
| 2. Availability | [Choose a property or an operation first](README.md#add-frost-damage-to-the-iron-great-axe). Combine search, category, operation and availability. Carry the selected operation into the form. Default to applicable properties. Search across applicable and inactive choices. Collapse missing prerequisites with a count. Explain what is missing, suggest compatible traits and allow adding anyway. Re-evaluate when a property appears or disappears. Hide impossible targets. |
| 3. Operations | Offer increases and decreases by points or percentage first. Distinguish percentage points from relative percentages. Collapse multiply, modifiable base replacement, fixed value, minimum and maximum. Offer conversion and gain as additional damage for compatible damage types. Explain each with an example and use the correct units. |
| 4. Values | Default to fixed. Support minimum–maximum ranges, scaling from another numerical value and linked formulas. Show only relevant fields, validate dependencies and explain the result. Roll each independent range separately when its consumer needs a value. Two 4–10 rolls span 8–20. |
| 5. Targets | Default to the current owner. Filter targets and properties by compatibility. Allow individual targets, all compatible targets and local or reusable selections. Collapse matching results with a count. Explain prerequisites. Keep activation checks out of modifier targeting, including indirect checks through selections. |
| 6. Calculation order | Resolve base properties and base modifiers, capture starting amounts by type, then calculate conversions and gains together. Apply eligible increases, multipliers, limits and rounding at their agreed stages. Follow the [damage origin rule](README.md#damage-origin). Reordering entries must preserve the outcome. |
| 7. Excess conversion | For each original type, scale all eligible conversion requests proportionally if their sum exceeds 100%. Preserve authored percentages, show requested and applied shares, explain the adjustment and recalculate as sources change. No source priority. |
| 8. Allied conversion | Prefer additional damage for ordinary beneficial auras. Require explicit acceptance for friendly conversion. Include accepted requests in proportional distribution. Declining conversion leaves independent benefits intact. Hostile effects follow their own resistance and immunity rules. Warn aura designers about interference. [Broader permissions](IDEAS.md#incoming-effects-from-allies) remain a future idea. |
| 9. Stacking | Automatically combine compatible changes and match stacking groups. Offer manual group assignment under Calculation settings where supported. Preserve each grant’s identity. Show interactions, requested and effective values and reasons for limits or suppression. Stacking rules own how bonuses combine. |
| 10. Scaling inputs | Default to the current effective value. When scaling, allow base or persistent values. Explain included sources, track relevant changes and flag cycles with the dependency path. |
| 11. Timing | The consuming action, effect or status selects automatic timing and whether to capture or refresh inputs. Keep specialised timing controls there. Show known timing in the modifier editor and inspect actual evaluations in Playtest. |
| 12. Validation | Validate as the designer edits. Keep valid rows quiet. Distinguish errors, warnings and information. Explain missing properties, missing context, suppression and limits. Allow intentional inactivity through save and publication. Preserve incomplete drafts and block publication of invalid calculations. Never silently change the draft to resolve an issue. |
| 13. Comparison | Compare every proposed change against the draft as it was when editing began. Show directly affected values, units, differences, beneficial direction and both range endpoints. Expand indirect changes, interactions and calculation steps. Example inputs are optional and temporary. Actual characters belong in Playtest. |
| 14. Reuse | Create entries directly in the owner. Duplicate within that owner only. Share through inheritance, traits, formulas and selections. No cross-entity copy, presets, promotion to standalone modifiers or separate modifier library. |
| 15. List | Group by owner and source. Expand local entries by default. Show inherited sources. Collapse trait and disabled groups with counts. Surface issues even when collapsed. Share search and filters and preserve scroll and expansion during edits. |
| 16. Editing | **+ Add modifier** opens focused property search immediately. Configure inline, suggest an amount-free name, allow custom names and show the contextual field guide. Collapse advanced controls and expand complex work in place. Confirm updates the draft and collapses the row. Cancel discards only this edit. Use the same controls across supported editors. |
| 17. Clean start | Remove only the reviewed starter entries and their assignments during implementation. Retain the capabilities needed to author new modifiers. See the inventory below. |

## Clean start inventory

The reviewed baseline is commit `07147b0` on `paul/RPG-169-weapon-editor`. It has 112 editable definitions. Removing these three alone leaves 109. Identify entries by identity and verify their contents before removal.

| Starter modifier | Key | Remove assignments from |
|---|---|---|
| Strength +5 | `boost_strength` | Orc race and Strong trait |
| Berserker speed | `fury` | Berserker class |
| Axe damage +10% | `axe_training` | Axe training trait |

Keep the four owners, Gruk, the low-health condition and all unrelated definitions. Remove the corresponding seeds from [defaults](../../game_data/defaults.gd) so they cannot return on a fresh install. Gruk will lose the two Strength grants, conditional attack speed and axe bonus. Rebuild representative examples as isolated test fixtures. No migration tool for these samples. Keep Git history, backups, user-authored data and published snapshots intact. Test publication in an isolated path.

## Delivery and verification

1. **Foundation and clean start.** Reuse the [schema](../../game_data/schema.gd), [local entries](../../game_data/local_entries.gd), [stat ownership](../../game_data/stat_owners.gd) and [targeting](../../game_data/modifier_targets.gd). Separate the internal modifier type from visible Game Data categories. Test an empty catalogue of completed modifiers, new compatible stats, stable identities, no dangling references, save, reopen and isolated publication.
2. **Calculations.** Extend the [stat graph](../../game_data/stat_graph.gd), [calculation engine](../../game_data/stat_calculation.gd) and [weapon report](../../game_data/weapon_design.gd). Reuse formulas, selections, inheritance and stacking. Allow both direct modifiers and traits to introduce a damage type. Preserve the weapon type’s primary physical type. Count a single grant once even when several windows display it. Independently added modifiers still follow normal stacking rules.
3. **Editor and integration.** Reuse Godot controls and the existing [modifier editor](modifier_editor.gd) and [weapon rows](weapon_modifier_list.gd). Verify creation, edits, duplicate, cancellation, locks, independent inheritance and previews in supported owners, Stats and Damage. Update tests and walkthroughs that rely on the former library. Run regression, data, wording and smoke checks.
4. **Follow-on systems.** Use the [conditional bonus rule](README.md#conditional-bonuses). An optional trait-wide condition gates all groups. All matching groups may contribute modifiers and effects together. Use explicit conditions for exclusivity and preview simultaneous matches. Finish trait activation, event timing, statuses, gameplay rolls and allied consent with their owning systems. Keep unsupported controls hidden. The [trait readiness requirement](refinement_checklist.md#before-creating-game-content) still applies.

Check the [modifier editor acceptance examples](refinement_checklist.md#modifier-editor-acceptance-checks) before marking implementation complete.
