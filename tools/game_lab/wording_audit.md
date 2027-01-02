# Game Lab wording audit

RPG-167 · Phase 2, Step 12B.1 · 2027-01-01 · Godot 4.8

**RPG-262 follow-up.** The [Skills page](../../docs/screenshots/game-lab-items-skills.png) names the assignment source. The [pinned result](../../docs/screenshots/game-lab-items-pinned.png) distinguishes saved damage from a local override and shows the effect of restoring it. During the next navigation review, check whether designers can tell a weapon type from a weapon, a proficiency from a reward profile, and browsing history from the inheritance chain.

The editorial pass and automated checks are complete. An independent player walkthrough is still open. Use the [terminology guide](terminology.md), [six decisions](refinement_checklist.md#game-lab-wording-audit) and [review checklist](README.md#wording-review) for future editors.

RPG-205 uses **Fixed**, **Range**, **Scaling** and **Formula** with short explanations and current values. Keep **Disabled** for a deliberate choice and **Inactive** for a missing prerequisite. Explain the missing value and how to restore it. See the [weapon example](README.md#manage-the-modifier-list).

## RPG-171 modifier editor

The modifier editor now asks which skills or effects qualify, separates manual membership from stacking rules and names the example definition. Calculation settings describe order and classification. The range example separates direct changes from changes to the frost bonus. The Field Guide explains ownership and lets designers inspect a source before leaving the form. Review these conventions again with the trait and condition editors and test comprehension with other designers.

RPG-206 labels the two sides **Property to check** and **Comparison property**. [Search](../../docs/screenshots/game-lab-condition-search.png) distinguishes Erik’s Strength from a weapon’s minimum. The [example](../../docs/screenshots/game-lab-condition-comparison.png) explains which rule passed and how much is missing. During the Weapon editor review, check whether designers distinguish built-in minimum values from extra requirements. During the Status editor review, use **Statuses on the target** when a group checks the target’s statuses.

## Scope and method

We reviewed the five existing tabs, including specialised editors, shared controls and the Game Data categories in [navigation](navigation.gd). The source inventory covered 41 Game Lab scripts and 34 scripts in the shared Combat Lab beta. A scan found 1,215 candidate lines in 49 scripts with quoted text in control creation, messages or text assignments. These are review locations. A line can have multiple controls and a generated caption may come from a field dictionary. We also reviewed property hints, dropdown choices, example text and representative validation and confirmation paths.

We traced the meaning of labels to the calculations they describe. We kept stored names and values intact, added shared display names in [editor layout](editor_layout.gd) and used the existing help, comparison and preview controls. We kept specialised explanations with their editors. No new gameplay systems or data conversions were required.

## Findings by task

| Area | Finding and change | Example or verification |
|---|---|---|
| 1. Navigation and shared controls | The field guide referred to “Save entry” while the button said “Save as draft”. Aligned the guide, refreshed tooltip, empty states and library-wide discard warning. | [Field guide](../../docs/screenshots/game-lab-focus.png) and the category walkthrough |
| 2. Properties and inheritance | A reset could mean one property or an entire list. Explain the source, which local changes are removed and what follows the parent again. | [Weapon editor](../../docs/screenshots/game-lab-weapon-editor.png), inheritance checks |
| 3. Equipment and materials | Replaced “blueprint” guidance with when to use a shared weapon type. Explained what stays saved if an armour piece is cancelled and how protection points are calculated. | [Wielding](../../docs/screenshots/game-lab-wielding.png), [armour type](../../docs/screenshots/game-lab-armour-type.png) |
| 4. Characters and stats | “Owned stat”, “Effective” and “Clamp” obscured the outcome. Use Stat, Final value and Fit to limits. Explain base limits, rounding, availability and individual changes. | [Erik and Frostbite](../../docs/screenshots/game-lab-stats.png), stat correction tests |
| 5. Traits and reusable entries | Grant terminology made the reach of a change unclear. Explain what a trait gives, when to inspect References and how to change only one use. | [Weapon links](weapon_builder.gd), [local entries](../../tests/game_lab_reusable.gd) |
| 6. Skills and proficiency | Explain how a skill shared by several weapons differs from a Moveset change. The highest qualifying reward level applies. Weight controls chance and zero skips a skill. | [Reward levels](../../docs/screenshots/game-lab-edit-profile.png), skill pool tests |
| 7. Modifiers | “Read from” and “Value source” were easy to confuse. Ask “Whose stat?”, “Read stat” and “Which value?”. Explain when temporary bonuses count. | [Local editing](../../docs/screenshots/game-lab-weapon-modifier-edit.png), [property search](../../docs/screenshots/game-lab-weapon-modifier-search.png) and [calculation inspector](../../docs/screenshots/game-lab-calculations.png) |
| 8. Conditions and tags | Clarify what is checked, how to follow a link and whether all, any or none of the checks must pass. Explain the consequences of merging tags. | [Condition](../../docs/screenshots/game-lab-conditions.png), [tags](../../docs/screenshots/game-lab-tags.png) |
| 9. Triggers and effects | An interval of zero can describe a continuous effect. Clarify duration, repeat intervals, copies, oldest replacement and group eligibility. Distinguish current effects from planned statuses. | [Property hints](editor_layout.gd), existing effects and stacking checks |
| 10. Formulas | Replaced an abstract calibration instruction with “Set protection for this example”. Show the input, desired protection, rating and arithmetic. | [Worked calculation](../../docs/screenshots/game-lab-formula-steps.png). With maximum 80, input 100 and desired protection 10, the rating is 700. |
| 11. Selections | “Candidates” gave little direction. Use “What to select”, “How many?” and “Which come first?”. Explain missing information and further modifier restrictions. | [Selection preview](../../docs/screenshots/game-lab-selections.png), ranked matching tests |
| 12. Stacking groups | Separate how many distinct slows count from how much they slow the target in total. Help explains when tags or a separate group make sense. The calculation details use the preview inputs. | [Movement Slows](../../docs/screenshots/game-lab-stacking.png), calculation checks below |
| 13. References and publication | Distinguish reminders, missing links, selecting defaults, confirming, replacing a saved draft and publishing. Unpublishing preserves the draft. | [Value review](../../docs/screenshots/game-lab-review.png), [publication](../../docs/screenshots/game-lab-publish.png) and [removal](../../docs/screenshots/game-lab-unpublish.png) |
| 14. Actions, animations, Combos and Playtest | Clarify whether an action edit affects one weapon or a family, how to restore an animation, how to inspect a transition and when changing a formation restarts the round. | [Action picker](../../docs/screenshots/game-lab-picker.png), [Combos](../../docs/screenshots/game-lab-combos.png) and [Playtest](../../docs/screenshots/game-lab-playtest.png) |

Other accessible entries include resource pools, progression, combat rules, behaviours, personalities, strategies and perception. The property guide explains the relevant units, timing or linked uses. A control that only stores design data does not establish support in combat.

## Verification

- 39 headless suites reported success, including Game Lab, Combat Lab, shared game data, Parry Lab and smoke. The separate storage baseline check passed. Some scene suites continue to print resource and RID diagnostics during Godot shutdown.
- [Wording checks](../../tests/game_lab_wording.gd) browse all 34 Game Data categories, visit all five tabs, verify save guidance on populated entries and check that all three displayed stat choices preserve their calculation keys. The checks compare snapshots before and after cancelling previews.
- With invented inputs of 40% and 20%, the weaker slow at quarter strength adds 5 percentage points. Changing it to 12% changes the explanation to 3 points and the total to 43%. At half strength the same extra slow adds 6 points, giving 46%. The current preview no longer mixes the edited rate with an example from the preset. The [stacking editor test](../../tests/game_lab_stacking_ui.gd) also checks three 15% Chilled stacks and one 40% Frostbound slow, giving 55% before other modifiers.
- Captured 47 views at 1280 × 720 using the OpenGL compatibility renderer. Reviewed the examples for fit, wrapping, scope and units. The width scan flags potential clipping on simple labels. It cannot cover all names, fonts, expanded states, validation combinations or translations.
- The walkthrough caught the save tooltip being overwritten on refresh. The formula test now finds the rating button by control name and still checks the numerical result. Gameplay scripts, definitions, published data and project settings are unchanged.

## Remaining work

| Finding | Classification and owner | Check |
|---|---|---|
| People familiar with these decisions cannot establish first-use clarity. | Independent player check below | Keep open until someone new completes it. |
| A group can already narrow matching with a selection. Creating a reusable filter from its settings still needs a workflow. | Step 12B.2 | Compare Cold Slows membership and winning groups before and after linking. |
| A few validator messages and modes also serve as keys. For example, stat correction recognises “Base value outside permitted limits”. | Phase 1–2 architecture audit | Separate identity from display text before rewriting these messages. Check both correction and publication. |
| Some controls disable keyboard focus. Long names and summaries still rely on ellipses or hover text. | Phase 4 interface review | Provide equivalent keyboard access and inspect long titles, local changes and disabled counts in narrow layouts. |
| Interactive terms, stat relationships, cross-editor navigation and comparisons vary by editor. | Phase 4 interface review | Inspect a linked entry and return without losing work. Test an inherited change and a shared edit. |
| Independent statuses, reactions and timers have separate lifecycle rules. | Steps 13 and 14 | Repeat the examples with real status applications and expiration. Keep the current preview labelled as examples. |
| Automated checking of every generated label is incomplete. | Future phase reviews | Extend checks for recurring issues. Recheck wording across related editors after each phase. |

### Weapon damage follow-up

The RPG-169 walkthrough checks the same 80 → 88 example in Stats and Damage. The expanded example shows how +10 to the base changes the bonus to 10% of 90. Both windows show the source, the change in points and the total before defences. During the independent player check, ask the designer to increase slashing by 10% and explain why a bonus to the wielder leaves the weapon total unchanged. Keep this check open until a new player tries it.

## Independent walkthrough

- [ ] Give an RPG player unfamiliar with these decisions an isolated draft. Keep the guide and expected answers out of sight. Ask them to open Movement Slows, predict what happens to Erik when Frostbite supplies three 15% Chilled stacks and Ice Nova supplies a 40% Frostbound slow, then change how much the weaker slow counts. Ask them to explain the limit, restore the original rule and cancel.
- [ ] Ask which action would save the draft and which would update the game. Record their first interpretation, any hesitation and the exact label that caused it.
- [ ] Compare their prediction with the preview. At 25% additional strength the total is 55%. At 50% it reaches 65% before the 60% cap. Recheck any revised wording with another new player.

Tester, date and observations are pending.

### Weapon editor follow-up for RPG-169

Use the [Frostbite walkthrough](README.md#try-the-frostbite-editor) in an isolated draft. Ask a new designer to identify the primary damage type, change only one axe, then explain which weapons will change after editing a shared trait. Check whether the labels for **Create a variant**, **Edit trait**, **Restore list** and **Restore base** help them predict the result. Ask whether two sources of Freeze mean two independent activation rolls. The editor lists references and makes no combined probability claim. Record confusion before revising labels.
