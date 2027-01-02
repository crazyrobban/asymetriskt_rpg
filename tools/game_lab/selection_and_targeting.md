# Selection and targeting

[Game Lab guide](README.md#shared-selections-rpg-163) · [Refinement checklist](refinement_checklist.md#proposed-implementation-priorities) · [System dependencies](../../GAME_SYSTEM_DEPENDENCIES.md#rules)

Step 12A.1 (RPG-163) covers definition selection and its first use in modifiers. The twelve decisions below also describe later work. Only the items marked **Now** are available. The [selection tests](../../tests/game_lab_selections.gd) and [editor tests](../../tests/game_lab_selections_ui.gd) show the supported boundaries.

**Example.** Erik equips Frostbite. A modifier selects Heavy attack once even if both an explicit choice and a tag match. A separate ring that grants its own bonus remains independent. When Ice Nova eventually finds enemies in an area, a world query will supply the candidates. Each hit can then apply Chilled. Chilled will own repeat applications on each enemy. A stacking group will compare the resulting slow with other slows.

## Shared random selection

**Agreed architecture, pending implementation.** A group provides named members. A selection filters candidates. Each requesting rule owns its draw count, duplicate policy and weights. The shared draw logic chooses from the eligible candidates. The requesting system decides how to use the result.

For example, Erik's proficiency reward and a berserker generation rule can use the same group of great axe techniques. Changing the chance of Whirlwind for the berserker leaves Erik's reward chances unchanged.

| Weight method | What the designer controls |
|---|---|
| Equal chance | Default. Each eligible entry gets the same weight. |
| Calculated weight | Choose a property, stat or formula to calculate each eligible entry's weight, including new matches. |
| Individual weight | Assign weights directly or override a calculated weight for one entry. Reset it to follow the rule again. |

Use the same controls wherever designers configure a draw. Show each effective weight and its chance on the first draw. With weights of 80 and 40, the two chances are about 66.7% and 33.3%. Recalculate after each pick without replacement. Keep exclusions and guaranteed rewards visible. Offer a repeatable example without changing saved data.

The [current proficiency implementation](../../game_data/proficiency.gd) still uses skill pools and falls back to the skill's AI weight. Follow the [migration checks](refinement_checklist.md#shared-random-selection) before retiring pools.

## Twelve decisions

1. **Share selection rules.** **Now** the [shared evaluator](../../game_data/selection_rules.gd) accepts candidates and context. [Modifiers](../../game_data/modifier_targets.gd) keep activation, source restrictions, direction and move slots. Use specialised providers for contributions, event recipients and world targets as their systems arrive. A provider decides where to look. A rule decides which candidates qualify.
2. **Choose local or reusable.** **Now** start locally inside a modifier or create a named selection in Game Data. Promote explicitly, link by stable identity, inherit future changes and keep only per-use differences. Restore each setting or the entire link. Verify dependencies, duplication, cancellation, reload and publication. Re-evaluate the rule against the supplied candidates on each request.
3. **Filter and explain.** **Now** support exact definitions, descendants, grouped tags, exclusions, a numeric property or stat comparison and a linked condition with nested All, Any and None. Exclusions win. A missing required fact stays unavailable, including under negation. Show each definition once with its reason. Add relationships, capabilities and live state only with providers that can supply them.
4. **Choose the value being read.** **Now** Automatic and explicit Base read inherited numeric values before modifier application. A bonus cannot raise a candidate over its own threshold. Before adding permanent, effective or current values, identify the calculation stage, take a consistent snapshot, reject direct and indirect dependency cycles and explain the value used. Reversing evaluation order must preserve the outcome.
5. **Keep roles distinct.** **Now** Source inside a selection condition means the candidate. A caller may also supply actor, skill, target and other supported context. Never guess a missing actor. Keep the modifier's own source independent. With events, expose compatible owner, wielder, attacker, caster, instigator and recipient paths. Give each a visible automatic choice, override and reset. Verify per-candidate results with different owners. Record earlier instigators only when event history exists.
6. **Order and limit.** **Now** zero means unlimited. Use ordered numeric priorities, highest or lowest first, with stable UUID ties. Modifiers rank the library of that kind, even when only one moveset is displayed. Preserve the reason for a limit rejection. Add consumer defaults, modifiable limits, formula or proficiency scoring and seeded random or weighted choices when required. Replaying a choice with identical inputs and random state should reproduce it.
7. **Choose when to check again.** With Steps 13–17, let each use choose automatic or explicit checks at activation, cast, impact, events, intervals, entry, exit or relevant changes. Support locked targets, fresh selection and replacement of invalid targets. Recheck only affected dependencies where practical. Show when and why a result changed. Verify that a repeated check alone cannot apply an effect twice.
8. **Find spatial candidates through Godot.** With the first spatial consumer, use Godot 4.8 areas, direct physics space queries and ray casts as appropriate. Reuse compatible shape settings locally or by reference. Explain and allow changes to defaults, dimensions, origin, orientation, overlap and obstruction rules. Test moving origins, growth, obstacles and multiple colliders per entity. Keep contact handling, projectile travel and propagation with the systems responsible for them.
9. **Reuse rules or results deliberately.** **Now** sharing a definition shares its configuration. Results are temporary. When actions have several stages, support a common snapshot, explicit refresh or sequential selection, chaining from a previous origin and combining results by union, intersection, exclusion or filtering. Deduplicate by the identity supplied by the consumer. Guard against cycles and inspect each step.
10. **Separate editing from gameplay permissions.** **Now** every designer can edit shared entries or adjust one use. The project has no creator identity. In Step 15, expose common parameters for convenience, keep gameplay modification rules independent and reuse the same parameter mechanism across mechanics. Defer deeper forwarding until the editor needs it.
11. **Keep evaluation independent.** **Now** providers supply inputs, the evaluator returns ordered IDs and explanations, and the caller acts on them. The evaluator writes no gameplay state. Use the same code in preview and supported gameplay paths. Add optional tracing and a separate tracker for additions, removals and history when persistent targets are needed. Keep shared definitions free of live instances.
12. **Use selections for collections.** **Now** an explicit list or a rule can describe a named collection of definitions. A local collection can become reusable. Keep specialised behaviour such as stacking, status expiry and equipment rules in its own system. For live collections, reuse Godot's scene and physics facilities to gather candidates and store transient results with the caller.

## Checks for later consumers

- [ ] **12B** — Pass active contributions with distinct grant and source identities. Two items may use the same definition. Count each grant once. On one target compare Chilled at 15%, 30%, 45% and 30% against Frostbound at 40%. Expect 40%, 40%, 45% and 40%. Keep the maximum number selected separate from the cap on combined strength.
- [ ] **12C and audit** — Apply a reusable calculation profile after selection. Verify unchanged unrelated stats, consistent draft and published results, locked values and the pending override priority review.
- [ ] **13–14** — Supply event roles and independent status instances. Repeat the Chilled example with reapplication and expiry on two enemies. Verify one enemy's history cannot change the other.
- [ ] **15–18** — Exercise shared parameters, skill targeting, equipment changes and independent grants. Test a cast whose target becomes invalid before impact.
- [ ] **Phase 4 and later consumers** — Review specialised editors together. Add spatial providers, live tracking and diagnostics as skills, movement, AI, surfaces, multiplayer and Playtest require them. Test Godot queries in a real scene before claiming runtime support.
