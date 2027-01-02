# Game Lab ideas

Keep future Game Lab ideas here in English. For a proposal that spans the editor and the game, describe the tool or experiment here and link to the [gameplay idea in Swedish](../../IDEAS.md). The [guide](README.md) describes the current beta. The [refinement checklist](refinement_checklist.md#proposed-implementation-priorities) sets the agreed priorities. Earlier design sketches below may overlap work already done. Names, layouts and numbers are examples to try.

- [Designer profiles](#designer-profiles) · [Publication history](#publication-history) · [Replacement suggestions](#automatic-replacement-suggestions) · [Custom resource categories](#custom-resource-categories)
- [Itemization](#itemization) · [Weapon materials](#materials-by-weapon-part) · [Material cost and item value](#material-cost-and-item-value) · [Craftsmanship](#craftsmanship) · [Rarity blueprints](#rarity-blueprints)
- [Shared reward system](#shared-reward-system) · [Optional proficiency for weapon types](#optional-proficiency-for-weapon-types)
- [Workspace](#workspace) · [Multiple pinned panels](#multiple-pinned-panels) · [Advanced undo history](#advanced-undo-history) · [Crash recovery](#automatic-crash-recovery) · [Restore a workspace](#restore-a-previous-workspace) · [Library search and favourites](#library-search-and-favourites) · [Model inspection](#interactive-model-inspection) · [Icon generation](#generate-an-icon-from-a-model) · [Nested editors](#nested-editors) · [Shared definitions](#shared-definitions) · [Hierarchical tags](#hierarchical-tags) · [Stat details](#expandable-stat-details) · [Behaviour overrides](#non-numerical-properties-and-behaviour-overrides) · [Multiple stacking groups](#simultaneous-membership-in-multiple-stacking-groups) · [Stack ownership](#stack-ownership-and-source-limits) · [Value change triggers](#value-change-triggers) · [Runesmith playtest](#runesmith-playtest) · [Inheritance](#inheritance) · [Animation library](#animation-library)
- [Playtest](#playtest) · [NPCs](#npc-behaviour) · [Equipment and progression](#equipment-and-progression) · [Combat](#combat) · [Incoming effects from allies](#incoming-effects-from-allies)
- [Movement](#movement) · [Turning](#control-profiles-and-turning) · [Terrain](#terrain) · [Jumping](#sprinting-and-jumping) · [Swimming and climbing](#swimming-and-climbing)
- [Stealth](#stealth-and-detection) · [Collisions](#collisions-and-pushing) · [Assistance](#movement-assistance) · [Network](#network) · [First movement trial](#first-movement-trial)

## Designer profiles

Let each designer select a profile remembered on that computer. Show who created, changed, reviewed and published each definition and when. If Paul adjusts Frostbite’s freeze chance and someone else commits the files, the team can still see who adjusted the chance. Defer attribution until Game Lab can identify the designer.

Everyone could continue editing freely. If ownership or permissions become useful later, distinguish permission to change a shared definition from the choice of which properties allow local overrides.

### Shared flags and personal reminders

For the initial flag system, everyone on the project can see and resolve reminders and missing prerequisite requests. A request can specify the missing resource and where it belongs. When someone creates it, offer to link it to the requesting drafts.

Once Game Lab can identify individual designers, consider an optional **Personal** setting for simple reminders, such as “Retest Frostbite against heavy armour.” Keep existing flags shared by default. Missing prerequisites and anything that blocks publication should always stay visible to the whole team.

## Publication history

Use Git to find earlier revisions for now. If comparing past balance changes becomes difficult, consider an in-app publication history. Record the time, an optional comment and the exact revisions of dependencies used in each publication. Store only changed definitions and share the history through Git.

When comparing Frostbite with an earlier release, show whether the difference came from the axe or from Freezing. Offer to restore the older definition to the working copy under the same permanent ID. Let the designer choose whether to include older dependencies and preview other affected items before changing anything shared. The game keeps its published version until review and republication. Decide how many versions to keep once we know how often people need them.

## Automatic replacement suggestions

During [assisted unpublishing](refinement_checklist.md#individual-publishing), designers choose how to resolve each published reference. Later, Game Lab could suggest compatible replacements and explain why each fits.

For example, when unpublishing Frostbite, suggest a published Steel Great Axe for Erik if he can equip it. A quest that depends on Frostbite’s freezing effect might need a different reward. Leave the choice open when there is no suitable match. Let the designer accept, change or dismiss each suggestion before reviewing the full set of changes.

## Workspace

Build on Combat Lab so a designer can create, inspect and try weapons, skills and enemies using mechanics the game already supports. The original six-tab sketch opened Game Data first and followed one draft across views.

| View | Example |
| --- | --- |
| Game Data | Bring most of Config here. Edit weapons, stats, damage, costs, effects and combat rules. Change Great Axe reach. |
| Characters | Equip a knight with the axe. Inspect the body, equipment, learned techniques and resulting AI choices. |
| Movement | Try a movement profile and inspect the transition from sprint to Heavy Attack. |
| Actions | Step through Heavy Attack to check grip, weapon path, hits and interrupt windows. |
| Combos | Compare end and start poses, timing, follow-ups and effects when chaining into Underhand Swing. |
| Playtest | Move freely, attack a dummy, spar with the knight or test an NPC group. Adjust speed, damage or stamina temporarily. |

Return to the same selection and control after testing. Keep published values, editable drafts and temporary experiments separate. Offer undo, redo, discard and saved experiment profiles. Half speed and unlimited stamina belong to the test. Publishing takes an explicit decision.

### Multiple pinned panels

Start with one pinned supporting panel. Revisit simultaneous pins if designers often switch between two calculations during the same edit. For example, edit Mithril while watching both Frostbite’s damage and its weight. Compare two visible panels with switching between saved views, especially at 1280 × 720.

Keep the definition, property and preview state visible on each panel. Reuse the same editing session and calculation services. Check that closing one panel leaves the other panel’s comparison and the open draft intact.

### Advanced undo history

If basic undo, cancel and reset prove insufficient, explore a timeline for each definition. Show changes in plain language, mark the last save and let designers compare two points before restoring an earlier state. Restoring a state would change the open draft only. Saving and publishing remain explicit choices.

Try adding 4–10 frost damage to Frostbite, editing the shared Frost Affinity trait, then returning to Frostbite. Could the designer undo the entire damage addition in one step and redo it without changing Frost Affinity? Compare this with undoing one field while the local modifier is still open. Keep navigation, filters and temporary examples out of the history.

### Automatic crash recovery

Explore keeping a temporary local copy of unfinished edits so a designer can recover work after an unexpected shutdown. Try crashing while editing a requirement on Frostbite. On restart, offer to review the weapon and its unfinished requirement together. Check for changes to the project before restoring. Respect an intentional **Discard and close** and never offer discarded work again.

### Restore a previous workspace

Consider an optional **Keep for later** choice for designers who want to resume after closing Game Lab normally. Let them reopen one unfinished definition or the whole workspace, including the current editor section, navigation path, filters and pinned panels. For example, return directly to Frostbite’s Requirements with the same condition open.

Keep both features optional and local to the computer, outside Git. Restoring a workspace should never save project definitions or publish changes. The initial close workflow only offers saving, discarding or cancelling.

### Library search and favourites

Keep independently collapsible sections and subsections for the first Library revision. Revisit these additions as the Library grows.

- Search category names and alternative terms. For example, “bonus” could find Modifiers and Traits. Temporarily expand matching sections and restore the previous layout when the search clears.
- Consider a separate search across definitions. A search for Frostbite could show its category and base type before opening it. Keep this distinct from filtering one entry list and preserve the current draft when following a result.
- Highlight the selected category. Show a star on hover or keyboard focus to add or remove a favourite. Hide Favourites when empty and let designers hide the section in settings.
- Offer **Expand all** and **Collapse all**. Restore the scroll position when reopening the Library. Remember favourites and navigation preferences on the same computer between sessions, outside shared project data.
- Keep the selected entry and any unsaved edits intact while searching, expanding sections or managing favourites. Try all three with an unsaved change to Frostbite.

### Interactive model inspection

Keep the [weapon preview in Identity](refinement_checklist.md#example-of-creating-frostbite) simple. Explore a separate viewer where a designer can rotate the Iron Great Axe, zoom in on the blade and reset the view. Try inspecting grip points and attachment positions while the weapon is equipped. Changing the view should leave the model and its settings untouched.

### Generate an icon from a model

Let designers frame the weapon in the [model viewer](#interactive-model-inspection), then capture the current angle as an icon with a transparent background. Preview it at inventory size before assigning it. If the axe already has an icon, show both versions and let the designer keep the original. Assigning an icon to one axe should leave the shared weapon type unchanged.

### Finding and editing content

Try three columns for categories, searchable resources and properties. Under *Equipment → Weapons*, filter by Great Axe, open Executioner’s Great Axe and follow its properties, moves, skills, effects and AI references. Offer create, duplicate, delete, replace, link and *Open in Playtest*. Explain each control, show its default and offer reset, *Extend* and *Full screen*.

| Category | Possible contents |
| --- | --- |
| Core | Stats, stat sets, tags, health, stamina, mana and progression |
| Mechanics | Effects, modifiers, conditions, triggers and combat rules |
| Abilities | Actions, skills, movesets, skill pools and proficiency |
| Equipment | Types, weapons, armour, accessories and consumables |
| Character growth | Races, classes, subclasses, traits and perks |
| AI | Profiles, personality, tactics and perception |

Create a template, an NPC or a generated character. For a human knight, set race, class, level, faction, fighter or civilian role, body, clothes, inventory, skills and personality. Swap the axe for a spear and inspect available actions, bonuses and preferred distances. Expand any calculated total to see its sources.

Follow links both ways. Open Stagger from a skill and inspect all 14 users, including Parry, Heavy Attack and Shield Bash. Before deleting it, replace or unlink those references. Flag missing links and circular inheritance or calculations.

### Nested editors

While editing Frostbite’s Shatter modifier, let the designer choose **Create condition** beside the empty condition field. Open the usual condition editor with a breadcrumb such as *Frostbite → Shatter → Target is Frozen*. Keep unsaved changes at each level.

**Save and link** would return to Shatter with the new condition selected. **Cancel** would return to the same field with its previous value. Neither action would save or publish Frostbite. Keep [reminders and missing prerequisite requests](README.md#outstanding-work) available for designers who want to finish the condition later.

### Custom resource categories

Start with predefined kinds and a common editor. Later, let designers build categories out of supported Godot resources. Alongside *Weapons → Great Axe → Frostbite*, try *Traps → Bear Trap → Poisoned Bear Trap*.

1. In *Core → Resource categories*, choose singular and plural labels, icon, menu location and whether the category uses types, inheritance, local overrides and confirmation. Generate *Core → Types → Trap types* and *Content → Traps*.
2. Select shared groups for damage, conditions, triggers, effects, 3D models and sound. Define requirements, defaults and inheritance. Add a reusable floating-point *Activation delay* in seconds, default 0, range 0–60. Allow inheritance, local changes and modifiers. Reuse it for explosives.
3. Give a contact-triggered bear trap a 0 s delay, 50 damage and restraint. Add poison locally. Try a weight-triggered pressure plate that activates an object after 0.5 s and a proximity rune that deals 30 damage and ignites its target after 1 s.

New behaviours such as placement, weight detection or restraint still need Godot code.

## Itemization

These are open design and balance decisions for the team. Use the existing Game Lab definitions to record agreed values where possible. The examples below are discussion material. No new editor features are required to make these decisions.

- [ ] **Base properties by item type.** Which values should every axe of the same type inherit? Agree on starting damage, weight, reach and other relevant properties for each type. How should a Great Axe differ from a Hand Axe before materials and traits apply?
- [ ] **Material values.** What unit do we use for each material? How much is one unit of iron, mithril, oak or leather worth? Which item properties does each material change, and by how much?
- [ ] **Crafting.** What does it take to make each item? Which ingredients and quantities are required, and what can the crafter choose?
- [ ] **[One or several materials](#materials-by-weapon-part).** Does one material describe the whole axe, or can the head, shaft and grip use different materials? Which choices affect gameplay?
- [ ] **[Rarity](#rarity-blueprints).** What makes an item Common, Uncommon or Rare? Should its material or traits set a minimum rarity?
- [ ] **[Craftsmanship](#craftsmanship).** Can two otherwise identical axes differ in quality? What determines that quality, and what does it change?
- [ ] **[Item value calculation](#material-cost-and-item-value).** How do the item type, materials, traits, craftsmanship and rarity affect the finished item's gold value? Should the team be able to set a higher value for an individual item?
- [ ] **[Durability and effectiveness](#durability-and-effectiveness).** What causes each value to decrease, and how quickly should each decline?
- [ ] **[Penalties for unmet recommendations](#penalties-for-unmet-recommendations).** What happens when a character equips an item without meeting its recommended requirements?

### Ideas to consider

#### Penalties for unmet recommendations

Erik has 13 Strength and the Iron Great Axe recommends 15. He can equip it. What should the shortfall cost him? Compare a higher stamina cost with slower recovery. Should the penalty be fixed or depend on how many points he lacks? If he misses several recommendations, how should penalties combine?

Discuss how to show the trade-off before equipping and what happens when Erik gains enough Strength. Keep this discussion specific to **Recommended** in [weapon equip requirements](refinement_checklist.md#weapon-equip-requirements).

#### Durability and effectiveness

In the [current design](refinement_checklist.md#item-durability), material sets base durability. Traits and other modifiers can change maximum durability. At zero durability, an item becomes **unusable**. The player keeps the item and all its properties. [Structural damage](refinement_checklist.md#character-structural-damage-and-item-durability) tracks the impact of repeated hits on the character separately.

Every item has a base maximum effectiveness of **100%**. Traits and other modifiers can raise or lower this limit. If an axe is at 80% effectiveness and its maximum rises from 100% to 110%, should the axe gain any effectiveness immediately? What happens if a temporary bonus expires while the axe is above its usual limit?

Traits and other modifiers can speed up or slow down durability loss, effectiveness loss or both. For example, an axe with a **Keen Edge** trait could retain its attack damage longer while losing durability at the usual rate.

If wear is enabled, **durability** tracks how much wear an item can still take. **Effectiveness** tells us how much of its usual performance it retains. Define the affected property on the equipment type so individual items inherit it. Start with one property per type.

| Equipment | What effectiveness affects | Example at 80% effectiveness |
| --- | --- | --- |
| Weapons | Attack damage only | An Iron Great Axe that normally deals 80 damage deals 64 (80 × 0.8). Its attack speed stays the same. |
| Armour | Protection | A breastplate that normally absorbs 40% of incoming damage absorbs 32%. |
| Shields | Damage blocked | A shield that normally blocks 90% of incoming damage blocks 72%. |
| Tools | Gathering or crafting efficiency, depending on the tool | A tool that normally gathers 10 units per minute gathers 8. |

For weapons, wear can reduce attack damage to **10% of normal** while durability remains above zero. A worn weapon can still trigger effects on a successful hit. Each effect keeps its own conditions and chance.

For future discussion, should effectiveness stay constant, decrease gradually or drop at specific durability levels? How should players restore durability? Revisit whether any equipment type needs more than one affected property.

#### Materials by weapon part

Keep one primary material in the [initial weapon editor](refinement_checklist.md#example-of-creating-frostbite). If [crafting with multiple materials](../../IDEAS.md#material-i-olika-vapendelar) becomes useful, try an optional **Materials by part** section. For example, Frostbite could have a mithril head, an oak shaft, a leather grip and silver decoration.

Change only the shaft and preview which properties would change and why. Check that the same material bonus cannot apply twice through the primary material and a part. Existing weapons should keep their values without requiring parts.

#### Material cost and item value

Show **Material cost** beside the finished item's **Gold value**. Give each material a price per unit. Multiply that price by the quantity the recipe uses and add up the costs for all materials. Use the recipe quantities even if the finished item weighs less.

Try an Iron Great Axe with these example prices. Two iron ingots at 5 gold each cost **10 gold**. If the axe type is worth 40 gold with ordinary iron included and a trait adds 10 gold, the axe is worth **50 gold**. Adding the iron again would charge for it twice.

Compare the planned [item valuation and merchant prices](refinement_checklist.md#item-valuation-and-merchant-prices) with an alternative that starts from material cost and adds the value of the work and any extra traits. Show how each result was calculated. Discuss whether the calculated value should be a minimum designers can raise and reset to automatic. Keep merchant offers separate.

#### Craftsmanship

Revisit whether **Craftsmanship** belongs in Identity as an optional measure of how well an item was made. Keep it out of the initial weapon form.

Compare two Iron Great Axes of the same type, material and rarity. Try Standard and Masterwork and show how each affects the [calculated gold value](refinement_checklist.md#item-valuation-and-merchant-prices). Check that quality is counted only once. Discuss separately whether craftsmanship should affect combat properties or come from crafting.

#### Rarity blueprints

Explore reusable definitions for Common, Uncommon, Rare and other tiers. Let designers set their order, colour and guidance for typical materials, traits and effects. Compare items with those guidelines and explain unusual choices. A future loot generator could use the same definitions. Keep scarcity separate from combat power and [craftsmanship](#craftsmanship). A ceremonial axe can be harder to find than a stronger iron axe.

**Simpler option to discuss.** A material or trait can specify the lowest rarity an item with it can have. Use the highest requirement among the material and distinct traits the item actually grants, including inherited ones. Default to Common when nothing requires a higher tier. Show what set the minimum, let the designer choose a higher tier and offer a reset to automatic. Test Frostbite with an Uncommon material and a Rare trait. Removing the trait should lower the automatic minimum while preserving a deliberate higher choice.

Keep [gold value](refinement_checklist.md#item-valuation-and-merchant-prices) out of the rarity calculation. If rarity influences price, check that the material or trait has not already been priced for the same scarcity.

## Shared definitions

Keep linked definitions in separate Godot `.tres` resources that open from the editor. Let runtime nodes handle movement, animation and hit detection. Use the same resolver for the game and the lab. Heavy Attack combines an animation, requirements, stamina cost, a swept weapon hit check, physical damage, Stagger, interruption rules, follow-ups and AI guidance.

| Skill using Heavy Swing | Damage | Stamina | Mana | Additional effect |
| --- | ---: | ---: | ---: | --- |
| Heavy Attack | 150% | 25 | 0 | Stagger |
| Flaming Strike | 120% | 30 | 15 | Fire damage and burning |
| Crushing Strike | 130% | 35 | 0 | Armour damage and a chance of knockdown |

Parry could use different clips for an axe, sword, dagger or shield. A warhammer might share Light Attack, Heavy Attack, Shaft Bash and Parry while adding a smashing overhead blow. Try the same components on a locked door with an animation, a consumed lockpick and an unlock effect.

### Optional proficiency for weapon types

Consider letting designers remove the proficiency assignment from a weapon type, for example an improvised weapon. Today the design calls for every weapon type to have a proficiency, even when it grants no rewards.

Explore whether using a weapon with no assigned proficiency should stop both experience gain and proficiency rewards. Preserve earned scores and any other weapon types that use the same proficiency. Show designers how removing the assignment differs from clearing only the reward profile.

### Shared reward system

Revisit this when designing progression. Could proficiency levels, quests, classes, crafting, faction ranks and loot use the same tools for granting rewards? Start with the existing proficiency profiles and skill pools. Let designers decide what is guaranteed, what the recipient can choose and what is drawn at random. Keep eligibility and timing with the system granting the reward.

Try a Great Axes milestone where Erik learns Hook and Pull and chooses one of two traits. Preview which rewards he keeps when switching from Frostbite to an Iron Great Axe. Compare that with a generated NPC receiving a weighted choice from the same eligible traits. Reuse [shared random selection](selection_and_targeting.md#shared-random-selection) for draws, with chances set by the reward rule independently of AI preferences.

### Separate creation of reusable conditions

**Deferred.** Follow the [local condition guideline](refinement_checklist.md#4-keep-conditions-with-their-owner). Revisit this if designers repeatedly update the same rule across unrelated skills, traits or effects and cannot share the behaviour through a common owner.

For example, Frostbite and Ice Nova could both use **Shatter**. If only Shatter requires a Frozen target, keep the check on that effect. If many unrelated actions must follow the same execution rules, a shared **Eligible for execution** condition might be worth maintaining separately.

If that need arises, try a separate workflow in **Game Data → Conditions** using the same editor as local checks. Let designers start empty, copy an existing condition or copy requirements from an entity. Give the shared rule a name and show where it is used.

When adding it elsewhere, distinguish **Link condition** (follow shared changes) from **Use as starting point** (make an independent, editable copy). Keep linked rules read-only at the point of use, with options to disable the link or open the shared definition. Preview affected uses before a shared edit. Keep existing data and links intact.

Assess effects, formulas, selections and triggers individually if a similar need arises. Existing reuse features can stay available.

### Hierarchical tags

In Step 10, categories only organise the tag library. Later, consider letting designers explicitly link a tag to a parent. If *Frost* has the parent *Elemental*, assigning *Frost* to Frostbite would let Erik use a ring that requires *Elemental*. A weapon tagged only *Elemental* would still fail a *Frost* check. Moving a tag between categories would leave these relationships unchanged.

Show how each match was derived, prevent circular links and count a match only once even if several tags imply it. Preview affected conditions before changing a parent. Until then, a reusable **ANY** condition can group *Frost*, *Fire* and *Lightning* for the ring.

### Stats and modifiers

For an Attack speed *StatDefinition*, try ID `attack_speed`, category Combat, unit %, default 100, range 10–300, a description and a flag allowing modifiers. Assemble stat sets to fit their owners.

| Owner or use | Example stats |
| --- | --- |
| Character | Strength, endurance, agility, intelligence, maximum health and mana, regeneration and carrying capacity |
| Combat | Attack speed, critical chance, balance, fire and bleed resistance, dodge distance and parry window |
| Item | Damage, mass, reach, handling, protection and maximum durability |
| NPC | Courage, aggression, patience, reaction, preferred distance and sight |
| Social and crafting | Bargaining, noise, crafting speed and faction reputation |
| Door | Maximum health, physical resistance and fire resistance |

Try health = 100 + 10 × Endurance and carrying capacity = 20 + 3 × Strength. Equip a ring granting 5 Strength and show the extra 15 capacity and its source. Remove the ring and check the recalculated total.

For each modifier, show the target, operation, amount, source, condition, duration and applicable actions. Berserker’s Rage could add 15% melee speed below 30% health. Fear could reduce courage. Show how flat additions and deductions, percentages, multipliers, overrides and limits apply in order. Trace weapon speed through character bonuses, skill multipliers, gear and temporary effects. A right-hand sword bonus should leave the left-hand dagger alone.

Keep phase timing, contact, cancellation, chains and AI rules separate. A 25% bonus on a 200 ms parry window gives 250 ms while keeping the shared animation intact. Track health, stamina, cooldowns, bleed timers, learned techniques and decisions per actor, and wear per physical weapon.

#### Expandable stat details

Try a small disclosure arrow beside each editable stat. Keep it closed by default. When editing an NPC, expand **Strength** without leaving the character. Use the existing [calculation breakdown](README.md#how-a-value-is-calculated) and reference information to answer three questions.

- **Where does this value come from?** Show the inherited or local base, each change and its source, then the final value. Expand the arithmetic, rounding and limits on demand. Explain why inactive bonuses do not count.
- **What does Strength affect?** Show this NPC’s results first, including indirect changes and requirements that would become satisfied or fail. Preview the old and new values as Strength changes. Offer **See all uses** for other definitions and conditional uses, separate from what is active on this NPC.
- **Where can I change this?** Use specific actions such as **Open ring**, **Edit carrying capacity rule** and **Add a Strength bonus**. Explain whether a change affects only this NPC or a shared definition. Where a direct link is unavailable, show the editor and setting to look for. Return to the expanded stat with unsaved edits intact.

Try the example above with a base Strength of 10 and a ring granting 5. Show **10 + 5 = 15 Strength**. Raising the base to 11 previews **15 → 16 Strength** and **65 → 68 carrying capacity** using the example rule **20 + 3 × Strength**. Let the designer follow that rule, return and cancel the edit.

#### Following derived values

**Future discussion.** How far should a designer be able to follow a calculation without leaving the current draft? Try both directions. From **Strength**, follow **Melee damage bonus → Frostbite damage**. From the final damage, work back through the bonus to Strength, the ring and training. Show the rule, the actual inputs and the intermediate result at each step. Generate explanations from the calculation that produced the value so they follow changes to the formula.

For example, 15 Strength at 0.5% per point gives 7.5%. Weapons training adds 0.5 percentage points for a total of 8%. Frostbite’s base damage of 100 then becomes 108. Change the ring bonus and check that every affected step updates.

Discuss when to **Expand** a value inline, **Inspect** it in a focused panel with a navigation trail and Back, or **Open editor** to change the underlying rule. How can we avoid deeply nested panels, handle repeated references and preserve unsaved changes? Would the same approach help explain properties, modifiers, conditions, status strengths, stacking groups and skills?

### Non-numerical properties and behaviour overrides

Explore whether traits, equipment or temporary effects could change a choice or behaviour. Examples include making Bleeding stackable, converting fire damage to frost, changing a single-target skill into an area attack or switching reapplication from Refresh to Extend. Keep this experiment separate from [numerical modifier support](README.md#which-stats-accept-modifiers).

Let the designer choose which properties allow these changes. Preview the original choice, the proposed result and the source. Try two conflicting overrides, a locked property and removal of the winning source. Check that the original behaviour returns when the last override expires and that a locked choice stays unchanged.

### Simultaneous membership in multiple stacking groups

Explore letting a single effect participate in several groups at once. [Step 12B](refinement_checklist.md#configure-groups-in-game-lab) gives each effect at most one primary group. Try a case where Ice Nova competes with Frostbite for the strongest Cold Slow and also counts towards a three-effect Magical Slow limit.

Preview which rule took effect and in which order. Check that Ice Nova reduces speed only once, that conflicting limits have a predictable outcome and that the preview explains what happens when the winning slow expires.

### Stack ownership and source limits

**Future discussion.** Keep these two questions separate from the [Step 12B stacking group rules](refinement_checklist.md#configure-groups-in-game-lab). Revisit each when a specific mechanic needs it.

- **Who applied each stack?** Try Erik applying three Bleeding stacks and Linus adding two to the same target. Could a shared count of five answer everything we need? If a skill consumes only Erik’s stacks or heals him for his own bleeding damage, discuss what each active stack must remember about the attacker, weapon or skill, strength and remaining duration. Compare a shared cap with separate caps per attacker. Consider whether a combat log needs any history after expiry.
- **Should a group limit how many different statuses one source can supply?** Try Frostbite applying two distinct slows and Ice Nova applying a third. Compare taking the two strongest with taking one per weapon, skill or character. Define what counts as a source before adding controls. Consider reusing the shared selection rules if a concrete use case warrants it.

### Value change triggers

Use [Erik and Astrid’s cooperative build](../../IDEAS.md#samspel-när-grundvärden-ändras) to test reactions to a stat’s base value. Show the actor, target, stat, old and new values, previous and current sources, and the reason for each event. Track the base separately from the result after modifiers.

| Event | Frostbite example |
| --- | --- |
| Override attempted | Astrid casts an ability that tries to set base damage to 160. |
| Override suppressed | Erik’s ring keeps 180. No value change occurs. |
| Base value changed | Count one change each time the resolved number changes, even when several reactions listen to it. |
| Base value increased | Astrid raises 180 to 220. Both *Unstable Power* and *Rising Fury* react. |
| Base value decreased | The buff expires and damage falls from 220 to 180. *Unstable Power* reacts again. |
| Previous value restored | The ring resumes control on that same decrease. *Rebound* fires once. |
| Override source changed | A second source takes over at 180. The source changes without an increase or decrease. |

Repeat the 160 test with a forced override among positive effects. Expect a decrease from 180 to 160. Repeat under a curse that sets damage to 40. The curse should keep control. Refreshing a timer or recalculating an unchanged stat should never trigger a value change.

Try optional filters for allied or external sources, a minimum change, an internal cooldown or a cap on activations per second. Test two allies whose reactions trigger each other. Show where the chain stops if a reaction would trigger itself directly or through the other ally.

### Runesmith playtest

Try the [Runesmith class](../../IDEAS.md#runsmeden-runesmith) and the [rules for competing base values](../../IDEAS.md#när-flera-effekter-ersätter-samma-grundvärde) with two copies of Frostbite. Inscribe only Erik’s axe. Show which source sets its base damage, which sources are suppressed and whether the wielder can change their order. Let a blessing expire while suppressed, then walk out of an ally’s aura. Verify that only eligible sources return.

Compare the same curse against two rune ranks. With 100 base damage and a separate 20% bonus, a successful curse setting the base to 40 gives 48 damage and triggers Frost Nova once. A master rune that blocks the curse leaves 120 damage. Trace the resisted attempt separately and check that reflection cannot loop. Verify the other axe stays unchanged.

## Inheritance

Store the differences from the parent’s stance, moveset, skill pool, AI and stats. Keep common cases shallow. Where useful, test a longer path from Two-handed weapons through Great Axes, Heavy Great Axes and Executioner’s Great Axe to the King’s Executioner’s Axe.

| Great axe | Damage | Mass | Example differences |
| --- | ---: | ---: | --- |
| Iron | 80 | 8 kg | Standard attacks |
| Steel | 100 | 8.5 kg | Standard attacks |
| Executioner’s | 120 | 10 kg | Bleed and Execution |

Let these three axes and Frostbite inherit Light Attack, Underhand Swing and Overhead. On Executioner’s, raise Heavy Attack from 150% to 180% damage and from 25 to 30 stamina, add a 20% bleed chance, disable Shaft Bash and add Execution. Keep its animation, windup, recovery and stagger duration linked. A shared preparation change from 300 to 250 ms should still reach it. Modify Parry on Frostbite, add Frost Nova and try replacing Heavy Attack with an ice attack. Compare adding Horizontal Cleave to the entire type with adding it only to Steel.

| Local choice | Base at 150% | Base raised to 200% |
| --- | ---: | ---: |
| Inherit | 150% | 200% |
| Fix at 180% | 180% | 180% |
| Add 30 percentage points | 180% | 230% |
| Multiply by 1.2 | 180% | 240% |

Default to editing locally. Show the base, effective value and source, using labels alongside colours for Inherited (grey), Modified (blue), Added (green) and Disabled (orange). Before a shared edit, preview all 24 weapons, with 19 updating, four fixed and one replacement. Offer per-field overrides and modifiers, and let designers add, disable, replace or detach a list while retaining links to its clips. Reset one change or all to follow the current base, now 200%.

Try the same approach on a royal knight with extra defences, a larger and more aggressive wolf, a raider captain with leadership, a stronger healing potion and an elite guard that changes only the knight AI’s reaction and precision.

### First end-to-end trial

Start with one weapon type, an iron axe, a heavy attack, a parry, Stagger, a modifier, a trait and an NPC. Make a second axe from the same type with its own damage and extra attack. Change the shared preparation time, save, reopen and compare the axes in the lab and, after publication, in the game. Restore inheritance on the second axe and verify it follows current defaults. If useful, migrate more Combat Lab tools gradually and explore loot, crafting recipes, trade, quests and environmental effects.

## Animation library

Browse *Game Data → Animations* from Movement, Actions and Combos. Filter by skeleton, weapon type, editable subcategory, skill and variant. Store categories independently of file and display names. An animation describes motion, a library groups compatible motions, a skill defines gameplay and links to a default animation and optional variants, and a moveset assigns skills to slots. A weapon selects a library and moveset with local exceptions. A transition joins the end pose to the next start pose.

Two weapons can share skills and use different clips. Several skills can share Heavy Swing with different rules. Review swimming before water works, or try water physics with a placeholder motion.

### Great Axe library

| Subcategory | Examples |
| --- | --- |
| Light Attacks | Diagonal Cut, Horizontal Cut, Quick Overhead, Reverse Cut |
| Heavy Attacks | Heavy Diagonal, Heavy Overhead, Underhand Swing, Sweeping Strike |
| Special Attacks | Spinning Cleave, Charging Strike, Leaping Strike, Armor Breaker |
| Secondary Attacks | Shaft Bash, Pommel Strike, Hook and Pull |
| Defence | Block, Parry, Deflection |
| Movement | Combat Idle, Combat Walk, Combat Sprint |
| Weapon Handling | Draw Weapon, Sheathe Weapon, Change Grip |

Use Light Attack and Heavy Attack until techniques need distinct names. In the full library, show *Heavy Diagonal — Right-handed Swing*, *Left-handed Swing* and *Wide Stance* with the skill name on each. Within Heavy Diagonal, show only the variant. Give Sweeping Strike Standard and Extended options. Keep IDs such as `greataxe_heavy_diagonal_right` stable across renames and moves.

1. Open *Game Data → Weapons → Great Axe → Black Iron Great Axe → Moveset*. Show the inherited Standard Great Axe skills and an option to add more.
2. Select the Heavy Attack slot. Filter skills to compatible two-handed axe attacks. Choose Heavy Diagonal and load its default clip.
3. Show *Animation Variation* only for multiple usable variants. Select Wide Stance. Switch to Heavy Overhead with one clip and hide the list. With no clip, show *Unassigned* and the creation guide.
4. Preview the actual body and weapon. Identify inherited and local choices, save only the exception and let *Restore inheritance* follow today’s base choice.

Start with a fixed choice. Later consider random permitted variants, alternating hands, directional input, stance or the preceding attack. Check that all players see the same variant and hit sequence.

Offer *Assign existing animation* when editing or creating a skill. Start with compatible rigs, weapon types and subcategories. *Show all* explains incompatibilities. Choose the shared skill or this axe alone. Preserve damage, cost and effects when swapping clips. Flag contact timing, path, displacement and follow-ups for review. List affected skills and weapons before replacing a shared clip.

Try Iron and Steel inheriting Heavy Diagonal while Executioner’s uses Heavy Overhead. All three still receive common light attack improvements. Changing Iron’s variant should leave Steel alone.

### Blender sources and Godot clips

Keep related poses together in Blender. Split work files when two people need to edit independently. Try exporting one clip at a time for new work so a heavy swing can be reviewed and replaced independently.

```text
blender/humanoid/great_axe/
    great_axe_attacks.blend
    great_axe_defence.blend
    great_axe_combos.blend
    great_axe_movement.blend

animations/humanoid/great_axe/
    light_attacks/diagonal_right.glb
    heavy_attacks/diagonal_right.glb
    heavy_attacks/diagonal_left.glb
    heavy_attacks/overhead_standard.glb
    heavy_attacks/underhand_left.glb
    secondary_attacks/shaft_bash.glb
```

Use one Blender Action per motion on the same reference rig. Export the selected clip with necessary skeleton data and avoid copying the body and gear into every file. First verify compatibility with the current player rig and procedural grips in Godot. Keep working procedures and combined clips during the trial.

Use similar groups for gaits, swimming, climbing, reactions, magic, interactions and gestures. Split skeleton families where needed. Mix procedural walking, imported swings with runtime grip correction and fully animated specials.

Link each import to a stable animation ID, source, file, clip name, rig, duration, looping and who supplies displacement. Record optional grips, poses, foot and weapon contacts and procedural adjustments. Count movement once. Attach the resource as a default or variant, inspect Heavy Diagonal → Underhand Swing in Combos and test against a dummy.

### Empty slots and creation guide

Allow named, unplayable slots. Filter assigned, unassigned, procedural, imported and hybrid motions. Keep development plans, tasks and test status outside the lab.

In *Movement → Swimming → Swimming Forward*, show `swimming_forward`, *No animation assigned*, *Animation creation guide* and *Assign existing animation*. Offer previews of assigned neighbours such as Floating, Diving, Surfacing and Leaving Water.

Adapt the guide to the source. *Design* describes the motion, *Blender* identifies the model and rig, *Export* supplies the name and path, and *Integration* identifies the destination slot and skill. *Copy animation request* prepares editable instructions for Codex with IDs, rig, weapon, reference poses, duration, transitions and paths.

> Create a forward swimming motion in Blender for the existing player rig. Try a seamless 1.2 s cycle with a horizontal body, coordinated strokes and kicks, natural torso rotation and the head above the intended waterline. Let the game handle displacement. Link the clip to swimming_forward and inspect the transition from floating.

For existing motions show the source, copy a change request, replace the clip or restore the original. Try more torso rotation on windup and a smoother recovery while preserving preparation, contact time and balance.

- Replace only the right swing on one axe. Reload and verify the left swing, other skills and other axes. Restore inheritance and change the default.
- Switch between zero, one and several clips. Check that no old variant leaks into a different skill.
- Try the same heavy swing with several body proportions. Check both hands on the shaft, planted foot, path, contact and transition. Rename the motion and verify every link.

## Playtest

Offer Movement alongside Training Dummy, Sparring, NPC Testing and Encounter. Use normal controls and the over-the-shoulder camera. Start free play or load a suggested setup, adjust it and restart from the same place. Carry forward useful Combat Lab experiments, including arena building, behaviour inspection and the event log.

### Environment

Open one Environment panel in every mode. Start on an empty plane. Move, rotate, duplicate and delete walls, pillars, crates, fences, doors, ramps and stairs. Offer an optional metre grid and spawn points with facing for players, dummies and NPCs. Save reusable arenas independently of participants and test conditions. Reset everyone together.

| Feature | Controls |
| --- | --- |
| Ground and ramps | Surface, grip, resistance, slope, length and direction |
| Stairs and obstacles | Step height, depth and width, obstacle height and gaps |
| Platforms and passages | Distance, elevation, corridor width and length |
| Stealth area | Light, cover, weather and ambient noise |
| Collision arena | Walls, slopes and breakable props |

Build a narrow corridor in Movement, pass a teammate and check axe clearance. Reuse it in Encounter to defend with a shield against a group. Vary only the width until two enemies can attack at once. Compare weapons, camera angles, NPC routing and foot contact on stairs.

### Comparison Mode

Save A, duplicate to B and change one variable. Record timed presses, releases and camera motion. Replay the same input from the same start and random seed on both sides. Recalculate each run so differences in footwork, speed and final position remain visible.

| Sprint and stop | A · Light gear | B · Heavy gear |
| --- | ---: | ---: |
| Speed at release | 6.8 m/s | 5.9 m/s |
| Stopping distance | 1.2 m | 2.1 m |

Mark braking and stopping points. Match entry speed to isolate braking. Pause, scrub a shared timeline, slow down, step a frame or restart both. Switch between full-screen views. Compare profiles, original and revised animations, dry stone and wet grass, or turning methods. Keep both versions until the designer chooses one. Never overwrite game data automatically.

### NPC behaviour

Combine weapon, skill, class and race settings to inspect [NPC behaviour](../../IDEAS.md#vad-formar-en-npcs-beteende). Give a trained human knight a great axe and 20% individual variation. Lock class and weapon, reroll one technique or generate a new individual. Compare Gruk, a reckless, vengeful orc berserker and axe master, with Whirlwind from training, a war cry from class and blood rage from ancestry.

Use fixed values to isolate faults, a fixed seed to repeat choices under identical input, and fresh randomness to compare individuals. Show alternatives, score contributions, unavailable techniques and actual outcomes. Distinguish missing the attack entirely, choosing to dodge and trying to parry too late.

Repeat a group encounter with independent attacks, at most two attackers and one at a time. Measure overlaps, player damage and time to read and parry the next attack. Try training, enemy type and difficulty as coordination factors.

### Equipment and progression

- In Game Data, try Armour → Heavy armour → Plate → Steel breastplate. Inherit protection while adjusting mass and mobility for mithril. Compare fit at equal weight.
- Strike a complete breastplate and a three-layer equivalent with a sword, spear and club. Change only the padding. Weigh blunt protection, mobility and mass against extra equipment choices and repairs.
- Compare a breastplate over cloth with full plate on the same body. Use the combined mobility to check whether [technique requirements](../../IDEAS.md#framtida-diskussion-om-rörelsekrav-för-stridsfärdigheter) make equipment choices clearer.
- Track proficiency per weapon type, including a sabre with its own progress. At 95 great axe proficiency, switch Erik to Frostbite and compare the same fight with and without separate familiarity and an upgraded Frost Nova.
- Vary [discoveries and combat experience](../../IDEAS.md#upptäcka-stridstekniker-genom-strid-och-utforskning) on one character. List eligible techniques, each contribution to selection weight and final percentages. Compare a direct draw with choosing one of three. Check that a missing attack always leaves a useful basic option.

## Combat

Expand a value to trace [effects and modifiers](../../IDEAS.md#förmågor-effekter-och-modifierare). A heavy hit of 180 might come from 100 base plus 50% for the attack, 10% for an enchantment and 20% for a trait. Set each attack’s base effect and bonuses, build a chain in Combos and inspect transitions and each hit’s contribution. Trace a parry, who staggered, what a ring restored and when Riposte was used or expired.

### Incoming effects from allies

Revisit [Erik’s choices about allied effects](../../IDEAS.md#ta-emot-effekter-från-allierade) once Playtest can exercise auras, conditions and statuses together. Start with one aura and two characters before designing a full permissions editor.

Give Robert an aura that heals, restores stamina, increases movement speed and converts physical damage to lightning. Warn the designer that conversion can reduce an ally’s damage. Compare it with granting additional lightning damage.

- At 20% health, Erik accepts stamina and speed, allows healing only below 10% and has not opted into conversion. Show the source and reason for each result. At 9%, the next healing tick should apply.
- Let Erik opt into conversion. Show how accepted conversions share available damage proportionally. Withdrawing consent should leave the other benefits intact.
- Test both triggered effects and ongoing modifiers. Check that preferences cannot bypass an immunity or reject hostile effects.

Compare simple category choices with optional exceptions for individual effects and conditions. Try existing tags, selections and conditions. Check whether players can explain the result without stopping combat to answer prompts.

### Learnable fighting styles

Explore [fighting styles learned through progression](../../IDEAS.md#stridsstilar-att-lära-sig) in **Characters**. Give Erik a defensive style through training and a berserker style through Great Axe proficiency. Preview which attacks each style would replace and which slots would stay the same. What should happen to his individual choices when he switches styles? Verify that the [default moveset](refinement_checklist.md#weapon-skill-slots) on the Iron Great Axe stays unchanged for other characters.

### Attack speed by phase

Compare the same heavy axe attack at normal speed, with a curse slowing windup and with fatigue slowing recovery. Ask a teammate to speed up recovery while the curse is still active. Can both players tell which part of the attack changed?

Try ×0.9 to ×1.1 around the original ×1.0. Compare time to contact and time until Erik can act again. Repeat with the strike locked and unlocked. Follow the [animation checklist](refinement_checklist.md#attack-speed-by-animation-phase) and [combat idea](../../IDEAS.md#tempo-i-attackens-olika-faser).

### Stamina and structural damage

In *Game Data → Combat rules*, set costs, minimum stamina, guard recovery threshold, recovery and the split between imbalance and trauma. Allow per-NPC overrides. Toggle separate curves for interruption on hit, self-interruption, time off balance, pushes, falls, destroyed armour, lost limbs and finishing opportunities. On a hit, try 80 health damage, 25 structural damage, 40 interruption strength and 30 push force. Specify allowed reactions.

Save the start and seed. Disable unlimited stamina. Show negative stamina, both components of structural damage, their sum, effects and next recovery. Log action, phase, contact, cost, before and after values, calculated risk and actual reaction. In preview, separate costs already paid at cancellation from extra miss or cancellation penalties. Hide gauges and check whether body language conveys the same information.

| Trial | Question |
| --- | --- |
| Start at 15 and swing for 25. Hit and miss. | Compare refusal, −10 and stopping at zero with extra recovery. When can the actor defend? |
| Block a 35-cost blow with 36, 35, 20 or 0 left. Then parry perfectly. | What protects the first hit? Check exact zero, broken guard and the next hit. |
| Rest with 35 trauma and 40 imbalance. | After a 3 s delay and 5 points/s, expect 35 left at 11 s. Compare rest, treatment and adrenaline. |
| Repeat a light hit on the same knight at 0, 25, 50, 75 and 100% structural damage. | Compare the [hybrid model](../../IDEAS.md#hybridmodell-för-avbrott-vid-träff) with 5, 10, 25, 45 and 70% interruption chances. Vary seeds. Check for no automatic fall at 100% and no reset on reaction. |
| Hit a protected arm, then an exposed injured arm with the axe. | Do location, protection and weapon restrict possible outcomes? |
| Have the player and knight perform strenuous actions without incoming hits. | Toggle self-interruptions. Can the player read the risk and choose a safer move? |
| Alternate two players’ attacks as the knight regains balance. | Does 1.5 s of extra resistance give the knight a chance to act? |
| Face the knight alone, with a priest and with both supporters. | Interrupt healing or leave the aura. Can we distinguish healed trauma from faster balance recovery? |

### Defence and action movement

Edit each action and phase in *Actions → Movement & Rotation*. Scope an iron axe edit to its own Heavy Attack. Show inherited sources and resets. On the timeline display allowed movement, guard arc, intended displacement and actual path. Separate input speed by direction (50% of 3.2 m/s gives 1.6 m/s), rotation in degrees/s, animation movement and retained momentum. Try a windup step of 0.35 m forward, 0.10 m sideways and 15° rotation even with no steering. Retain 30% entry speed and check for double counting.

Show each turning cap as both a percentage and degrees per second. Vary stamina cost on impact, imbalance, trauma and knockback independently for each guard stance and movement direction. Compare the drawn arc with actual contact on the shield or weapon. Log phase, entry speed, direction, hit location, stamina spent, imbalance, trauma and displacement.

1. Repeat Heavy Attack without input, then move forward, back and sideways. Distinguish input from animation.
2. Block one blow on level ground while stationary, advancing, backing up, sidestepping or bracing. Fix load, stamina, structural damage, attack direction and defence values, then vary one at a time.
3. Swap a buckler for a tower shield. Attack head-on and just inside and outside the arc. Can the braced defender turn in time? Repeat on gravel and a slope.
4. Compare a successful parry, failed parry and broken guard. Check when stepping, turning and countering return with free camera and lock-on.
5. Redirect a roll and a guarded sidestep at launch, midway and on landing. Compare final positions and return of control.

### Interruptions

Keep voluntary cancellation windows in Actions and allowed transitions in Combos. Under *Game Data → Combat Rules → Interruptions*, expose priority, resistance calculation, structural damage, repeat protection and the range where chance applies. Show base, phase contribution, inherited overrides and effective result on the Actions timeline.

| Phase | Preparation | Windup | Swing | Recovery |
| --- | ---: | ---: | ---: | ---: |
| Stagger resistance | 10 | 20 | 60 | 10 |
| Push resistance | 0 | 10 | 25 | 0 |

In *Playtest → Movement → Interruptions*, select both actors and actions. Drag contact on the target timeline and step across the phase boundary. Show the hit, active phase, who controls movement and why the action continued or stopped. For example, 20 base + 60 phase − 15 manual structural damage penalty gives 65. A strength 40 hit lets the swing continue. Display points separately from percentages.

- Compare contact on the last windup frame and first swing frame. Does only the first interrupt? Do both deal health damage?
- Roll just before and after a cancellation window opens. Compare an enemy hit that can interrupt earlier.
- Change armour, phase bonus, stamina or structural damage individually. Test just below, at and above resistance.
- Pair 0 and 100% structural damage with the same seed. Change seeds between pairs to measure weak-hit interruptions.
- Push a shield bearer with and without bracing. Distinguish displacement, guard break and return of control.
- Alternate group hits in Encounter. Compare no protection with 1.5 s extra resistance. Can the target defend while remaining vulnerable?

## Movement

Use the [movement proposals](../../IDEAS.md#rörelse-utrustning-och-färdighetsutveckling) for gameplay context. Select character, equipment and profile at the top, for example *Warrior · Current equipment · Custom*. Identify a shared edit or individual exception before editing. Show inherited sources and reset. Pick a category on the left, preview in 3D centrally and adjust values on the right. Put timeline, playback and overlays below the preview.

Show current and default values, per-field reset and a two-way explanation. For braking, “Raise this value to stop sooner when you release the key. Lower it to slide farther.” Label game features, lab-only features and prototypes. Keep *Extend*, *Full screen*, *Save* and *Cancel*. *Open in Playtest* carries the draft, character, gear and profile across, then returns to the same control.

### Settings, animations and transitions

- **Settings** covers general rules, exploration, combat, acceleration, momentum, turning, sprint, jumping, landing, stealth, sound, load, mobility, stamina, exhaustion, collisions and pushing. Use [action settings](#defence-and-action-movement) for specific attacks and defences.
- **Animations** covers relaxed, ready and exhausted idles, all walk directions, jog, run, sprint, combat sprint, turns and pivots, upright and crouching stealth, takeoff through landing, trips, staggers and getting up. Move the floor in treadmill mode to keep feet visible. Orbit, pause, slow down, loop and step frames.
- **Transitions** compares end and start poses as in Combos. Build Idle → Walk → Sprint → Jump → Land → Heavy Attack → Recover. Drag the landing-to-attack boundary and loop that segment.

For a forward exploration walk, try a 0.95 m step, 1.8 steps/s, 12 cm foot lift, 35° arm swing, 12° torso rotation, 4 cm lateral sway and 5° forward lean. Compare calculated speed with measured travel.

Try Sprint → Heavy Attack with automatic foot selection or a chosen left foot, a 250 ms hybrid blend and 75% retained speed. Compare linked timing with overlapping 150 ms upper-body and 300 ms leg blends. Lock the planted foot and preserve weapon position. Show foot contact, slip distance, centre of mass, direction and weapon path. Repeat on the other foot, then play with the game camera. Measure input to first visible response.

### Movement monitor

During a sprint, show 5.8 of 7.0 m/s, acceleration 3.2 m/s², turning 145°/s, load 63%, mobility 82%, stamina 74/100 and structural damage 15%. On wet grass at 12°, grip might be 78%, left foot down and right airborne. Toggle travel, body and camera directions, contact and sliding, centre of mass, momentum, collision shape, jump arc, sound radius and guard arc independently.

Offer repeatable setups for sprinting to a marker and braking or reversing, jumping a ditch and timing the first attack, climbing a hill under different loads, identifying the footstep a guard heard, passing a relaxed or braced teammate and retreating behind a shield until guard breaks.

### Control profiles and turning

Switch saved profiles mid-test with the same actor and gear. Try [camera-led controls](../../IDEAS.md#styrning-och-mållåsning) first. Lock-on should respect action limits and allow a fast enemy to flank.

| Profile | Without lock-on | Strafe and backpedal | Free camera | Sprint turn |
| --- | --- | --- | --- | --- |
| Camera-led | Face camera heading | Always | Hold Alt | Optional pivot |
| Travel-led (Elden Ring reference) | Face travel | Locked on | Normally free | Pivot |
| Hybrid | Follow travel exploring and camera fighting | In combat | Exploring | Pivot |

Change one rule at a time. Keep strafing but turn on S during exploration. Separate camera following, torso twist, stationary footwork and sprint pivots. For eight directions try 100% forward, 90% forward diagonal, 80% sideways, 70% back diagonal and 65% backward.

Under *Turning & Rotation*, keep camera response immediate. Independently try instant facing, smooth catch-up, head and torso leading a foot pivot, or momentum with speed and load affecting braking, radius and reversal. Try 65° head and 35° torso limits, step at 45° difference and use a full turn at 135°. Set caps of 540°/s stationary, 450 walking, 360 running, 180 sprinting and 400 in combat stance. Toggle weight, armour restrictions, momentum and animation phase separately.

In *Actions → Directional control*, graph Heavy Attack caps of 360, 180, 60, 10, 20 and 180°/s across preparation, windup, acceleration, contact, follow-through and recovery. Compare a dagger thrust that can redirect later.

Replay from a fixed foot-level view or orbit. Label arrows for body (green), camera (blue), travel (yellow) and attack (red). Draw the torso limit before stepping. Repeat manually over the shoulder and compare 10 and 45 kg in the same armour.

- Turn 45°, 90° and 180° in place. Check torso, pivot timing and foot slip.
- Reverse at a sprint, then run a circle. Measure braking distance and radius.
- Strafe around an enemy with and without lock-on. Check guard direction and crossed feet.
- Run an enemy behind the character. Can the body catch the camera before a flank opens?
- Move the target during different heavy attack phases. When does redirection stop? Does the path match the visible weapon?

### Terrain

Define reusable surfaces in Game Data with grip, movement resistance, stability and sound. Use the [surface examples](../../IDEAS.md#underlag-och-grepp) for starting values. In Environment change surface, condition, slope and direction on a ramp. Save wet grass, 25° uphill, 35 kg load, armour limits on, 40% structural damage and full stamina. Draw travel and surface normal arrows, mark braking distance and trace grip, stability and stamina.

- Sprint uphill and brake downhill. Compare time to top speed, stamina use and stopping distance at matched entry speeds.
- Walk on ice, then turn sharply while sprinting. Compare slowing first and adding studs.
- Sidestep across the slope and block the same heavy blow from several directions. Check footing.
- Dodge in mud at 10 and 45 kg in the same armour. Compare distance, cost and time to act again.
- Tackle downhill, miss, then sweep. Check overrun and visible weapon contact across heights.
- Shield bash the knight on different surfaces with fixed damage, gear and force. Separate reaction, displacement and fall injuries.

### Sprinting and jumping

Build adjustable obstacles, ditches, platforms, slopes and drops in Environment. Predict arc and landing before takeoff. Overlay the actual path, first ground contact and return of control. Save the start and switch from live input to slow or frame-by-frame replay. Toggle weight, armour limits, terrain, structural damage, fall damage and landing techniques one at a time.

| Controls | Trial values |
| --- | --- |
| Sprint | 7 m/s top speed, 0.6 s acceleration, 0.4 s braking, 1.5 m minimum radius and 8 stamina/s when charged |
| Jump | 0.8 m height, 95% forward speed retained, 15% air control, 12 stamina and 0.25 s recovery |

- Run on a road, through snow and uphill. Repeat in combat. When does stamina drain? Can two players travel together?
- Brake, turn, raise guard and tackle with a hit and a miss. Mark stopping distance, guard readiness and overrun. Give running attacks their own animations and properties in Game Data.
- Approach a log, wall and fence straight on and obliquely. Test automatic crossing, stopping, passing alongside and jumping manually.
- Widen a ditch and vary run-up and load. Compare predicted and actual landings, air control and routes both players can manage.
- Drop onto stone and soft ground from several heights with and without a landing technique. Log impact speed, stamina, imbalance, trauma, health damage and recovery.
- Jump a low sweep and a chest-high swing. Try a jumping attack. Inspect the weapon path frame by frame and check the counter opportunity after a miss.

### Swimming and climbing

| View | Experiment |
| --- | --- |
| Game Data → Movement Abilities | Create a movement, choose how it is acquired and use *Add requirement*. Set thresholds, consequences, speed, distance, acceleration, momentum, costs, recovery, charges, collisions, interruptions, AI guidance, animations and allowed transitions. |
| Game Data → Movement Rules | For swimming and climbing, vary or disable the influence of weight, mobility, strength, grip, buoyancy and training. Inherit or override values per ability. |
| Characters → Capabilities | Show available moves, sources, proficiency, gear contributions and reasons for difficulty or failure. Open the source item or temporarily ignore its influence. |
| Movement | Inspect hands, feet and grips when walking into water, swimming, reaching the bottom or pulling up from a hang. |
| Playtest | Use normal controls, Environment, Comparison Mode and Network for cooperative trials. |

Show each current value and both thresholds on one scale. Identify the deciding requirement and contributing items. In the [35 kg comparison](../../IDEAS.md#utrustningens-sammanlagda-påverkan-och-gränser-per-rörelse), break out strength, training and equipment separately for the mage and warrior.

Expand *Swimming · Struggling to stay afloat* to see the load scale, breastplate and backpack contributions and next threshold. Explain controls in context, for example “Raise this threshold to carry more before swimming becomes strenuous.” Try 2.5 m/s maximum sinking speed, 45 s of air and 5 stamina/s. Allow sinking, walking on the bottom and dropping gear. For climbing try rest, negative stamina, emergency pack release and assistance from another player.

Save trial profiles separately from game defaults. For one breastplate, start with gradual weight, mobility and buoyancy effects. Compare a swimming ban and a small speed penalty. Soften consequences if water mainly obstructs the group.

| Setting | Forgiving | Balanced | Realistic |
| --- | --- | --- | --- |
| Weight influence | 25% | 65% | 100% |
| Armour restriction | 25% | 75% | 100% |
| Swim in plate | Slower | Strenuous | Likely to sink |
| Climb in plate | Higher stamina cost | Much harder | Very demanding |
| Exhaustion | Slower | Risk of failure | Severe consequences |
| Remove equipment | Fast | Moderate | Slow |
| Oxygen consumption | Low | Moderate | High |

Build a water course with adjustable depth, width, current strength and direction, waves, temperature, bank slopes, submerged obstacles and platforms. Track speed, depth, buoyancy, air, stamina and time to shore. For a climbing wall vary height, slope, material, wetness, slipperiness, hold spacing and fall distance. Place rests, ledges, ropes and ladders. Mark reachable holds, weight-bearing limbs, stamina and the location and cause of lost grip.

Save input and start state. Keep one replay as reference. These illustrative results assume 10 m of still water and 100 stamina. Measure when the knight actually sinks.

| Measurement | Unarmoured | Full plate | Enchanted plate |
| --- | ---: | ---: | ---: |
| Swim speed | 2.0 m/s | 0.5 m/s | 1.4 m/s |
| Stamina/s | 5 | 22 | 9 |
| Idle sinking speed | 0 m/s | 1.5 m/s | 0 m/s |
| Crossing time | 5 s | Sinks first | About 7.1 s |

- Swap breastplate and cloth for full plate at equal weight. Disable load, mobility and buoyancy effects individually.
- Reduce weight influence from 100% to 50%. Test below, at and above each threshold. Can players anticipate the change? Can we improve crossing without editing items?
- Drop a pack in a current or accept help. Check recovery and both players’ view of gear, motion and air.
- Climb dry and wet stone. Add a rest or safety rope. Test resting, retreating, continuing and catching a fall.
- Approach a castle wall with different classes. Lower a rope for a companion. Check that every party has a route and NPCs choose feasible paths.
- Remove Boots of the Wind in midair. Repeat with another source of the same ability. Check options in flight and after landing.

### Stealth and detection

Replay one guard route and change one input at a time. Open the owning definition from each view with source, explanation, default and reset.

| View | Controls |
| --- | --- |
| Movement and Actions | Base sound per gait and action, including timing |
| Game Data → Equipment and Terrain | Item, armour piece and surface sounds |
| Game Data → Modifiers | Stealth proficiency, traits and effects |
| Characters → Perception | Hearing, field of view, sight range and motion sensitivity |
| Characters → Behaviour | Suspicion gain and decay, investigation threshold and search duration |
| Environment | Temporary rain, background noise, light and obstacles. Set guard spawns in the trial. |

Draw a growing sound ring, field of view, alertness, last known position and each NPC’s investigation target. Log time, sound source, base value, each change, final audible distance, listener distance and reaction. Toggle equipment, surface, training, ambient noise and obstacles separately.

- Follow a person upright and crouched in a square and behind a low wall. When does crouching attract attention?
- Place unseen raiders 5 and 7 m away. Walk on gravel in plate with and without rain. Check the [6 m example](../../IDEAS.md#smygande-rörelseljud-och-upptäckt) and repeat with audio muted.
- Cross grass, gravel and water. Change boots and twist in plate while stationary. Distinguish foot, surface and armour sounds.
- Cross before, during and after thunder. Measure attenuation through a closed door.
- Throw a stone while a teammate sneaks past. Does the guard investigate the impact without learning either new position?
- Break sight around a corner and make another sound. Trace combat, search, chosen trail and return to patrol.

### Collisions and pushing

Start *Collision & Pushing* head-on at 0° on flat stone. Save both actors together. Give deliberate pushes, tackles, shield techniques and kicks separate animations, requirements and stamina costs in Game Data and Actions.

| Setting | A | B |
| --- | ---: | ---: |
| Body mass | 85 kg | 70 kg |
| Equipment | 35 kg | 15 kg |
| Strength | 18 | 12 |
| Speed | 6 m/s | 0 m/s |
| Stance | Charging | Braced |

Vary surface, slope and angle. Toggle momentum, equipment mass, strength, structural damage, secondary collisions and environmental damage. Draw contact, direction, relative velocity, force and before/after positions. Log displacement, stamina, balance lost, injury and time until each can act.

- Meet in a doorway with hard blocking, soft displacement or situational collision. Test passing, bracing to hold and lowering guard to reopen.
- Walk, push and charge into a dummy, an active enemy and the same enemy in a group.
- Tackle a small goblin, light Rogue, charging knight, braced shield bearer and giant. Change only angle or grip. Measure displacement, stagger and overrun.
- Vary distance to a wall, fence, second enemy or stairs. Separate the initial shove from later contacts, falls, fire and water in the log.
- Press shield against shield with and without support from behind. Trace exhaustion, guard break and the rest of the line.
- Repeat on two computers. Check positions, interruptions and openings for jitter and duplicate pushes.

### Movement assistance

In *Movement → Settings → Assistance*, group controls under body and foot placement, input, surroundings and combat. Start with Balanced. Change and reset each field independently of control and turning profiles. In Actions limit each attack’s aim assistance to the current phase’s turning allowance.

| Feature | Minimal | Balanced | Assisted |
| --- | --- | --- | --- |
| Auto-step and ground contact | On | On | On |
| Corner correction | Off | Small | Moderate |
| Edge protection | Off | Situational | Strong for voluntary movement |
| Input buffer | Short | [Per action](../../IDEAS.md#tidiga-knapptryck-och-sena-hopp) | Long |
| Late jump allowance | 0 ms | 100 ms | 200 ms |
| Attack aim | Off | Small correction | Moderate correction |
| Target distance | Unchanged | Unchanged | Optional correction |

Replay identical input with assistance off and on, then compare profiles. Colour requested and actual paths separately. Show the player’s request, character limit and actual correction. For example, 35° steering plus 4° at a door frame gives 39°. Ground contact and corner help are active, edge protection is off and a dodge has 84 ms remaining. Mark input, earliest legal action and why it fired or expired.

- Change stair height. Check when a higher step or manual choice is needed and whether the foot lands on the tread.
- Pass through and alongside a narrow door. Check for snagging and unwanted steering.
- Back up, sneak, sprint and jump around the edge of the late jump allowance.
- Cross a rocky slope. Check ground contact, bouncing and unwanted grounding mid-jump.
- On a narrow bridge compare a step, dodge and enemy shove at the same edge.
- Move the target. When does axe tracking end? Does the attack miss beyond reach?
- Chain attacks and a dodge just inside and outside the input buffer. Add a long stun and check for a stale roll.

## Network

Offer Network alongside Environment in every Playtest mode. Keep arena, characters and inputs fixed. Change round-trip latency, packet loss and delay variation (jitter).

| Profile | Round trip | Packet loss | Jitter |
| --- | ---: | ---: | ---: |
| Local | 0 ms | 0% | 0 ms |
| Excellent | 20 ms | 0% | 2 ms |
| Good | 50 ms | 0.1% | 5 ms |
| Average | 100 ms | 0.5% | 15 ms |
| Poor | 200 ms | 2% | 30 ms |
| Terrible | 350 ms | 5% | 75 ms |

Delay a single update, disconnect briefly, transfer hosting deliberately or simulate a crash. A sample guest monitor might show 3 of 4 players, 86 ms round trip, 12 ms jitter, 0.4% loss, local prediction on, 0.08 m error, two corrections/s, 0.14 m maximum and a heavy attack awaiting host confirmation.

Overlay labelled translucent poses for local prediction (green), host confirmation (blue) and a remote player’s view (yellow). Highlight large deviations in red. Timestamp each pose to distinguish display delay from position errors.

Compare the same input under two profiles. Pause on contact and inspect input time, host receipt and both outcomes. Repeat on two computers across separate networks and swap hosts. Use the [multiplayer movement proposals](../../IDEAS.md#rörelse-i-flerspelarläge) as context.

| Trial | Check |
| --- | --- |
| Sprint and stop in the courtyard | Correction frequency, distance and teammate’s view of the stop |
| Reverse quickly and turn cameras independently | Immediate local response and independent cameras |
| Meet in a doorway, then brace with shield raised | Smooth passage and a held doorway on both screens |
| Parry at the last valid moment, then just outside | Delayed valid input succeeds and late input fails |
| Evade one blow by stepping, rolling and using Blink | Matching hit, position and cost |
| Shield charge, then push the same enemy together | Matching direction, distance and interruption without duplicate impacts |
| Push someone off a ledge with edge protection on | Matching fall, landing and damage |
| Host leaves mid-push in a boss fight | New host continues motion and remaining effects without repeating the hit |

## First movement trial

Take the character, equipment and profile from Characters and Movement into Playtest. Build a doorway, stairs, a hill and varied surfaces in Environment.

1. Travel together, then fight. Travel boots should help on the road. Sheathing a weapon mid-fight should leave that bonus inactive.
2. Run through the doorway, stop downhill and reverse in combat. Compare light and heavy loads in the same armour, then change armour at constant weight.
3. Avoid the same axe swing with a roll and a guarded sidestep. Compare position, stamina and recovery. Remove and replace the pack and check the learned technique remains.
4. Give a player and an NPC the same technique through different sources. Switch between class requirements and skill points without editing movement code or animation.
