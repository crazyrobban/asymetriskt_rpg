# Game Lab terminology

Use this guide when writing or reviewing editor labels, choices, explanations, previews, warnings and confirmations. See the [wording review](README.md#wording-review) and [audit results](wording_audit.md). Some examples describe planned status behaviour.

Write for RPG players with no development experience. **Give each concept a consistent name.** Adapt the surrounding words to the task. For example, in a weapon editor the wielder is the character holding the weapon. In Erik's preview, name Erik when he is the wielder.

## Workspace actions

- **Apply to Frostbite** changes the local component in Frostbite's draft. Name the owner.
- **Save draft** writes the selected definition to the project. **Save as complete** also confirms the current values. **Publish** updates the game separately.
- **Unfinished** counts unsaved work. A saved draft can be incomplete without having unsaved edits.
- **Uses** shows what this definition depends on. **Used by** shows what depends on it.
- **Last saved**, **Current weapon** and **Preview with unfinished edits** identify the three inputs to a [damage comparison](shared_workspace.md#try-it-with-frostbite).

## Name fields by their role

When fields hold the same kind of information, name each one by the part it plays. A designer should be able to tell them apart even if the layout changes.

| Task | First field | Second field |
|---|---|---|
| Compare the attacker's stamina with the target's | Property to check | Comparison property |
| Convert slashing damage to frost | Source damage type | Destination damage type |
| Check whether a skill is affordable | Remaining stamina | Required stamina |

Use **Compare with** to choose the method. Label the input **Comparison value**, **Comparison property** or **Comparison formula** to match that choice. For a range, label both ends **Minimum value** and **Maximum value**. Keep the same roles in previews and error messages.

## Make relationships explicit

Name the connection when a label could be read in two ways. **Statuses on the target** tells the designer whose statuses the check reads. **Target statuses** could sound like an instruction to select statuses.

| What the designer wants to know | Example label |
|---|---|
| Who has the status? | Statuses on the target |
| What applied it? | Chilled applied by Ice Nova |
| Where did the damage come from? | Damage from Frostbite |
| What grants the skill? | Skills granted by Frostbite |
| What changes movement speed? | Modifiers affecting movement speed |
| Which weapon requires this much Strength? | Strength required by Frostbite |
| Who wears the armour? | Armour equipped by Erik |

Use the same relationship in suggested group names, collapsed summaries, choices and previews. Only mention the source when it matters. **Chilled on the target** can come from any source. **Chilled on the target applied by Ice Nova** checks a specific source.

## Keep familiar RPG terms

Use **Damage**, **Armour**, **Weight**, **Duration**, **Cooldown**, **Skill**, **Trait**, **Buff** and **Debuff** directly. Show units where they matter. Explain game-specific rules, such as whether an extra hit refreshes a duration.

## Keep important Game Lab terms and explain them

| Term | Meaning in Game Lab | Example |
|---|---|---|
| Definition | The settings that describe something in Game Data. | Frostbite is a weapon definition. |
| Property | One setting on a definition. | A weapon has a name and a weight. |
| Stat | A numerical value with rules for how it is calculated or used. A numerical property can be linked to a stat. | Erik has 20 Strength. |
| Inherited | Follows a value from a parent definition. | Frostbite gets its weight from Great Axe. |
| Override | A change that replaces an inherited setting for this use. | Reset Frostbite's weight to follow Great Axe again. |
| Local | Stored inside the definition that uses it. | A local condition belongs to Frostbite. |
| Reusable | A separate definition that several entries can link to. | Frostbite and Ice Nova can share a condition. |
| Trait | Grants a capability or property. An optional condition controls when the trait is active. | Cold Blooded grants bonus damage against Chilled enemies. |
| Group | A manually maintained collection of one kind of definition. | Breath attacks includes Fire Breath and Frost Breath. |
| Stacking rules | How matching numerical changes combine. | Only the strongest bonus applies. |
| Matching skills | Skill definitions that pass the current filters. | A match can exist before a character learns it. |
| Modifier | Changes a number while its source is active. | A ring adds 5 Strength. An axe adds 4–10 frost damage. |
| Trigger | The event that starts a check or action. | When Frostbite hits an enemy. |
| Condition | A requirement that must be met. | The enemy is Chilled. |
| Effect | What happens when the rule runs. | Deal 20 frost damage. |
| Status | A state that can remain active on a target. | Chilled slows Erik for five seconds. |
| Stack | One unit of a status on a target. One application can add several stacks. | Three stacks of Chilled still count as one distinct status. |
| Tag | A description other rules can look for. | Cold and Slow are separate tags. |
| Selection | Rules that identify which entries qualify. | Cold Slows selects effects tagged both Cold and Slow. |
| Stacking group | Rules that decide which eligible values count and how to combine them. | Movement Slows combines the slows from Chilled and Frostbound. |
| Formula | A calculation that turns inputs into a result. | A 20% slow at 25% strength adds 5 percentage points. |

**Matching**, **active** and **counted** answer different questions. A slow might match a group, be active on Erik and still add nothing to the total because stronger slows count first. Say what the limit controls. Use “how many” for a number of effects, “how much” for the combined strength and “how many stacks” for copies of a single status.

**Reusable** describes a definition that can be linked. **Shared** describes the effect of editing that definition across its linked uses. Tell designers which uses will change. A local override can keep the link. Making a local copy removes it.

Use **Override** for inheritance in the editor. When a calculation replaces a number, use the actual operation, such as **Set base to** or **Set fixed value to**. They happen at different stages.

## Translate technical wording into the user's task

| Technical wording | Example wording | Check before using it |
|---|---|---|
| Recipient | Who receives the bonus? | A damage target and the character receiving a bonus can be different. |
| Scope | Which skills does this affect? | Name the kind of entry the filter selects. |
| Value source | Which Strength value should be used? | Keep whose stat is used separate from which bonuses count. |
| Contributions | Different slow statuses | Say whether the rule counts stacks, distinct statuses or active effects. |
| Secondary effectiveness | Each additional slow applies at 25% of its normal strength. | Use the configured percentage. |
| Circular dependency | Strength depends on damage, and damage depends on Strength. Change one formula. | Name the actual values and the action that breaks the loop. |

### Worked example with invented values

Erik starts with 20 Strength. His ring adds 5 and a temporary blessing adds 10. Frostbite uses Erik's Strength to calculate damage.

| Calculation term | Choice shown to the designer | Strength |
|---|---|---|
| Base | Base Strength | 20 |
| Persistent | Strength without temporary effects | 25 |
| Effective | Strength including temporary effects | 35 |

A preview can show the actual numbers when the inputs are available. Keep the same meanings in [stat calculations](README.md#stat-calculations-rpg-158), help and validation messages.

## Keep actions distinct

- **Reset** restores the stated starting point. Use **Restore base** when the setting will follow the parent or default again.
- **Apply to draft** accepts changes in the open draft. **Save** writes the draft to storage. **Confirm selected** records which saved values were reviewed. **Publish** updates the data used on the next game launch.
- **Cancel** discards the pending edits in the current editor. State what will be discarded when another editor or draft remains open.
