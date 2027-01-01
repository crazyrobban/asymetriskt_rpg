# Modifier editor scope review

**Design agreed through decision 17. Implementation pending.** This review supersedes earlier plans for a standalone modifier library, inherited modifier overrides and migration of the three starter modifiers. The [beta walkthrough](README.md#shared-and-local-modifiers) describes the software before this change.

## Architectural rule

A modifier is a numerical operation owned by an entity. Generate the available choices from compatible properties, stats, damage types, supported operations and the owner’s context. An empty modifier library must still allow full creation. For example, defining a modifiable **Corruption resistance** stat for characters should make it available under **Wielder** without creating an “Increased corruption resistance” record or writing a dedicated editor.

Keep operation definitions, input types, units, bounds, target compatibility and calculation rules independent of completed entries. Use one numerical value editor and one calculation path wherever these operations are supported. Adding a new kind of operation can require code. Adding another compatible stat to an existing operation should require data alone.

## Editor decisions

| Decision | Agreed behaviour |
|---|---|
| 1. Ownership | [Manage each grant independently](README.md#inherited-modifiers-and-traits). Edit, duplicate or remove a local modifier. Disable or re-enable a whole inherited modifier or trait by source. Re-enabling uses current source values and keeps local additions. No replacement action. Keep base property overrides separate. |
| 2. Availability | Default to applicable properties. Search across applicable and inactive choices. Collapse missing prerequisites with a count. Explain what is missing, suggest compatible traits and allow adding anyway. Re-evaluate when a property appears or disappears. Hide impossible targets. |
| 3. Operations | Offer increases and decreases by points or percentage first. Distinguish percentage points from relative percentages. Collapse multiply, modifiable base replacement, fixed value, minimum and maximum. Offer conversion and gain as additional damage for compatible damage types. Explain each with an example and use the correct units. |
| 4. Values | Default to fixed. Support minimum–maximum ranges, scaling from another numerical value and linked formulas. Show only relevant fields, validate dependencies and explain the result. Roll each independent range separately when its consumer needs a value. Two 4–10 rolls span 8–20. |
| 5. Targets | Default to the current owner. Filter targets and properties by compatibility. Allow individual targets, all compatible targets and local or reusable selections. Collapse matching results with a count. Explain prerequisites. Keep activation checks out of modifier targeting, including indirect checks through selections. |
| 6. Calculation order | Resolve base properties and base modifiers, capture starting amounts by type, then calculate conversions and gains together. Apply eligible increases, multipliers, limits and rounding at their agreed stages. Follow the [damage origin rule](README.md#damage-origin). Reordering entries must preserve the outcome. |
| 7. Excess conversion | For each original type, scale all eligible conversion requests proportionally if their sum exceeds 100%. Preserve authored percentages, show requested and applied shares, explain the adjustment and recalculate as sources change. No source priority. |
| 8. Allied conversion | Prefer additional damage for ordinary beneficial auras. Require explicit acceptance for friendly conversion. Include accepted requests in proportional distribution. Declining conversion leaves independent benefits intact. Hostile effects follow their own resistance and immunity rules. Warn aura designers about interference. [Broader permissions](IDEAS.md#incoming-effects-from-allies) remain a future idea. |
| 9. Stacking | Automatically combine compatible changes and match stacking groups. Offer manual group assignment under Advanced where supported. Preserve each grant’s identity. Show interactions, requested and effective values and reasons for limits or suppression. Stacking rules own how bonuses combine. |
| 10. Scaling inputs | Default to the current effective value. Under Advanced, allow base or persistent values. Explain included sources, track relevant changes and flag cycles with the dependency path. |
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
2. **Calculations.** Extend the [stat graph](../../game_data/stat_graph.gd), [calculation engine](../../game_data/stat_calculation.gd) and [weapon report](../../game_data/weapon_design.gd). Reuse formulas, selections, inheritance and stacking. A trait introduces a missing weapon damage type. A modifier cannot create one. Count a single grant once even when several windows display it. Independently added modifiers still follow normal stacking rules.
3. **Editor and integration.** Reuse Godot controls and the existing [modifier editor](modifier_editor.gd) and [weapon rows](weapon_modifier_list.gd). Verify creation, edits, duplicate, cancellation, locks, independent inheritance and previews in supported owners, Stats and Damage. Update tests and walkthroughs that rely on the former library. Run regression, data, wording and smoke checks.
4. **Follow-on systems.** Use the [conditional bonus rule](README.md#conditional-bonuses). An optional trait-wide condition gates all groups. All matching groups may contribute modifiers and effects together. Use explicit conditions for exclusivity and preview simultaneous matches. Finish trait activation, event timing, statuses, gameplay rolls and allied consent with their owning systems. Keep unsupported controls hidden. The [trait readiness requirement](refinement_checklist.md#before-creating-game-content) still applies.

Check the [modifier editor acceptance examples](refinement_checklist.md#modifier-editor-acceptance-checks) before marking implementation complete.
