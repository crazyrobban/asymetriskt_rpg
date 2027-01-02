# Game Lab beta

## Designer control

The designer stays in control. A designer should be able to tell what they are editing, what they can do, how and why to do it, who else is affected, what changed, why something did not work and how to undo it without consulting a manual. This takes precedence over individual layout conventions.

Use plain language and relevant choices. Keep common tasks short. Make additional controls discoverable, explain automatic choices, show deliberate exceptions and provide selective reset. Show consequences before confirmation and keep cancellation safe. Give comparable controls consistent behaviour. Keep ownership visible and separate shared changes from local editing.

Use compact rows with **Edit**, a duplicate icon and a remove icon. Provide tooltips and keyboard access. Offer four levels of detail through visible instructions, short hints, read-only inspection and deliberate navigation to a dedicated editor. Preserve drafts and the return position. Use the same calculation, comparison and feedback services across editors. Each system explains its own results. Keep specialised tools independent.

[Session handover](../../SESSION_HANDOVER.md) · [Modifier editor scope](modifier_editor_scope.md) · [Refinement checklist](refinement_checklist.md) · [Game Lab ideas](IDEAS.md) · [Publish one definition](#publish-one-definition)

Open [game_lab.tscn](game_lab.tscn) in Godot 4.8 and press **F6**, or run this command from the repository root.

```sh
godot --path . tools/game_lab/game_lab.tscn
```

[Game Data](../../docs/screenshots/game-lab-weapon-library.png) · [Field guide](../../docs/screenshots/game-lab-focus.png) · [Weapon picker](../../docs/screenshots/game-lab-picker.png) · [Actions](../../docs/screenshots/game-lab-actions.png) · [Characters](../../docs/screenshots/game-lab-characters.png) · [Inspect](../../docs/screenshots/game-lab-inspect.png)

Game Lab opens on **Game Data**. Use **Characters** to choose a fighter, **Actions** to tune a move, **Combos** to compare poses and **Playtest** to try the draft.

The [original beta](../combat_lab_beta/README.md) remains available. Each lab has separate local settings.

### Shared editor workspace

Start with the [Frostbite walkthrough and workspace safeguards](shared_workspace.md). Game Data keeps the Library, active owner, scope and save state visible while you edit. Use **Information**, **Changes**, **Problems** or **Reminders** for details. Pin **••• → Calculation** to compare weapon damage while inspecting a linked definition. See the [embedded modifier](../../docs/screenshots/game-lab-workspace-modifier.png).

### Navigation panels

Open [Game Data](../../docs/screenshots/game-lab-weapon-library.png). Choose a category to see what it does and an example. Where entries exist, use the list to choose one. Even a single search result waits for your click. Open **About** while editing to read the same guide or explore a related guide. **Back to editing** returns to the current draft. Examples use invented values and never create definitions.

| Where to look | What you will find |
| --- | --- |
| Core | Stats, Materials, Modifiers, Conditions, Statuses, Triggers, Effects and Traits |
| Items → Base types | Shared designs such as Weapon types and Armour types |
| Items → Item definitions | Individual items such as Frostbite and the Iron great axe |
| Organisation & Targeting | Tags describe things, Groups list hand-picked members and Selections find entries that match rules |
| Abilities | Skills, Movesets, Animations, Proficiency and Skill pools |
| Mechanics and Calculations | Stacking groups and Combat rules under Mechanics, Formulas under Calculations |
| General, Characters and Intelligence | Existing definitions for resources, progression, character foundations and behaviour. Edit individual characters in the Characters tab. |

**Try it.** Choose [Traits](../../docs/screenshots/game-lab-library-traits.png) and expand **How is this built?** to see how a frost bonus could depend on Chilled. Follow **Modifiers** to the [operation catalogue](../../docs/screenshots/game-lab-library-modifiers.png). A 20% increase takes 100 damage to 120. To apply a modifier, open the item that should receive it and choose **Modifiers** there. The catalogue has no separate modifier records. Under **Calculations → Formulas**, **Browse formula templates** opens the existing templates.

**What works today?** Open **View** in the Library. **Show planned categories** starts off. It reveals [Statuses](../../docs/screenshots/game-lab-library-statuses.png), Accessory types, Consumable types, Ammunition types and Ammunition as guides only. **Show development indicators** starts on. *Partial* means some editing or gameplay work remains. *Under review* means the design may change. Turning the labels off leaves the support explanations and available actions intact. Check **What is supported?** before relying on an example in gameplay.

**Keep your place.** Core and Items start expanded. Fold each section independently. Use the far-left strips to reopen the Library or entry list and **Pin** to [keep both visible](../../docs/screenshots/game-lab-library-pinned.png). Search, filters and list position are remembered per category for this session. Filtering never switches the entry being edited. A direct reference opens its destination without the introduction. Existing specialised forms keep their own controls.

**Switching entries** keeps unfinished work in memory. Use the arrows to return, or choose **Unfinished** to resume, discard or selectively save drafts. Apply or cancel local input before saving its owner. Specialist creation tools may ask you to finish their form first.

The [catalogue](library_catalog.gd) supplies category placement, support information and editor routes. The [navigation controller](library_navigation.gd) shares panels and the [category guide](category_intro.gd) across editors. [Weapon navigation](weapon_navigation.gd) handles the embedded form. Keep explicit Library choices separate from programmatic inspection for previews. See the [panel checklist](refinement_checklist.md#navigation-panels-across-game-lab) and [weapon walkthrough](#try-the-iron-great-axe-editor).

### One editing session across views

Where an editor offers both compact and expanded views, give the designer control over when to switch. Keep one edit open across both views. Share the working values, temporary examples, opening comparison, validation, calculations and actions. Remember the selection, expanded groups and scroll position. Changing views or returning to a parent group must never confirm, cancel or save an edit.

For example, in the [Condition editor](refinement_checklist.md#11-edit-in-compact-and-expanded-views), start with Frostbite requiring 15 Strength. Change it to 20 in the compact view, expand the editor, change it to 25 and return. The field should show 25 and the comparison should still start at 15. **Cancel** restores 15. **Confirm** keeps 25 in Frostbite's draft. **Save weapon** writes that draft to the library.

### Names, summaries and design notes

Use three distinct kinds of text throughout Game Lab. A **name** helps a designer find an entry. A **summary** explains what its current rules do. An optional **design note** explains why someone chose those rules.

For example, a group named **Winter's Vulnerability** could require the target to be Chilled or Frozen. Its note might say “Give allies a way to prepare an enemy for Erik's attack.” If the designer removes Chilled, the summary should now say **The target must be Frozen**. Keep the custom name and note unchanged.

The shared description system should use effective rules and evaluation results. Each view chooses how much to show. Keep summaries consistent across editing, inspection and Playtest while respecting which draft or published version each view uses. Keep generated text ready for localisation.

Some editors already support notes on definitions. The [shared design notes feature](refinement_checklist.md#shared-design-notes) extends that pattern to other editors and local rules. Notes are optional team context. They never affect gameplay or appear in player-facing summaries, tooltips or failure messages.

## Editor completion

Use the [seven checks](refinement_checklist.md#standard-editor-completion-process) for every editor. Start with a named example and follow it from a new draft through inspection, cancellation, saving and reopening. Test publication in an isolated library. Check the rendered screen and the shutdown log. An editor can be ready for authoring while some gameplay systems still need live tests.

Each calculation preview should tell you what changed, which sources counted and why others did nothing. The preview and the detailed explanation use the same calculation. Temporary examples let you test a value without changing a character or saving the example. Use the same controls for similar tasks and keep each editor's specialist choices where they belong.

See [modifier verification](refinement_checklist.md#rpg-205-modifier-workflows). To repeat the Iron great axe workflow in a temporary library, run `godot --headless --verbose --path . --fixed-fps 60 --script tests/game_lab_modifier_workflow.gd` from the project root.

## Playtest baseline (RPG-148)

The clean beta starts with 109 shared definitions. It keeps all four axes, their types, 16 animations, the skills, movesets, proficiency rules and the three character templates. Playtest also uses the training dummy, the sparring knight and the 34 entries in the NPC catalogue, including the Raider and Demon Imp. Their scenes and AI are independent of the sample definitions.

Empty categories still support creation. The armour examples below use [isolated test data](../../tests/game_lab_fixtures.gd). You can create your own types and materials directly from the armour form.

## Create armour, armour types and materials

See the [refinement checklist](refinement_checklist.md#armour-protection-and-structural-damage) for proposed material bonuses and structural damage tests.

Open **Game Data → Items → Item definitions → Armour → + Create armour**. To start the beta on Armour, run `godot --path . tools/game_lab/game_lab.tscn -- --armour`.

To follow the example from an empty library, first use **+ Create new** beside the type to create **Plate**. Set its protection factors to 150% slash, 130% pierce and 90% blunt. Create **Mithril** beside the material and give it 15% magic resistance. Both selections return to the form.

1. In the [creation form](../../docs/screenshots/game-lab-armour-create.png), choose **Chest**, **Plate** and **Mithril**. Name the piece **Royal Mithril Breastplate**. A slot and type are required. You can leave the material empty.
2. To make a new construction, choose **+ Create new** beside the type. Name it **Royal plate** and choose **Plate** under **Inherit from**. In [Protection](../../docs/screenshots/game-lab-armour-type.png), raise piercing protection from 130% to 140%. Choose **Create armour type** to return to the piece with Royal plate selected.
3. Try **+ Create new** beside the material. Name it **Tempered Mithril**, inherit from **Mithril** and add 12% frost resistance under [Resistances](../../docs/screenshots/game-lab-armour-material.png). It keeps Mithril’s 15% magic resistance. Choose **Create material**.
4. Choose **Open editor**. Under **Physical**, enter 10 kg. Changing the material leaves the weight alone. Under [Protection](../../docs/screenshots/game-lab-armour-editor.png), set base protection to 80. The preview shows 120 points against slashing, 112 against piercing and 72 against blunt hits. Switching to ordinary Plate would give 104 against piercing.
5. Choose **Create armour** to save the piece in the project. Combine slot, type, material and search to find the [finished piece](../../docs/screenshots/game-lab-armour.png).

Each new type or material has its own Undo step. Cancelling its editor returns to the form without saving that definition. Cancelling the piece leaves any definitions you already created in the project. You can also manage them directly under **Armour types** and **Materials**.

Change a shared definition to update all pieces that follow it. Change a number on one piece to override just that field for the piece and any variants that inherit it. Editing a number back to its inherited value restores inheritance. Adding a trait, effect, modifier or tag keeps future grants from the type and material. Removing an inherited link in the current picker disables its visible grants on this piece. Add it again to restore them. **Restore base** clears all edits to that field or list. A saved whole-list replacement from an older beta stays a replacement until you restore it.

Equip the piece in **Characters** to check weight, base protection, noise, resistances and linked bonuses in **Inspect**. The damage-specific protection preview uses example values for comparing designs. Live hit damage, movement restrictions, wear and equipment requirements still need gameplay support.

## Create a weapon type and a weapon

A type holds the settings a family of weapons shares. A weapon is an individual item you can equip.

Try linking a trait on Great Axe, then adding another in **Frostbite → Traits**. Later additions on Great Axe reach Frostbite alongside its own trait. Other axes do not gain Frostbite’s addition. The same trait granted twice is active once. Independent numerical modifiers can stack. Save keeps edits in the working library. Cancel discards the editor session. Publishing remains separate.

The [inheritance model](../../game_data/inheritance.gd) supports selected grants, individual sources, numeric entry overrides and conflict checks. The [change inventory](inheritance_changes.gd) supports selective resets. In Traits, switch between inheriting all traits and keeping selected ones. Disabled grants can be restored individually.

### Direct configuration and optional reuse

Let designers configure settings on the definition they are working on. Offer **Save as reusable…** when the same setup would help elsewhere. Use the same controls, data structure and validation for both workflows. Make the owner and the source of each inherited setting visible.

The following ten rules guide the planned moveset workflow.

1. Assign skills directly to supported slots on a weapon type.
2. Allow slots to remain empty.
3. Make reusable movesets optional.
4. Offer to save the current assignments as a reusable moveset.
5. Allow selection of an existing compatible moveset.
6. Share the assignment controls and data structure across weapon types, weapons and movesets.
7. Let a weapon override and restore each slot independently.
8. Keep inherited assignments linked to their source, including when a weapon type has configured its slots directly.
9. Keep reusable movesets independent of one another. A moveset cannot inherit from another moveset.
10. Store direct assignments on their owner without creating a separate local moveset entity.

For example, Great Axe can assign Shaft Bash to Thrust directly. Frostbite can inherit that choice and change only Overhead. Selecting a reusable moveset should never silently discard those choices.

### Link, copy and save as reusable

Use these three actions consistently across Game Lab wherever a configuration can be reused. Name the settings being shared and explain what will follow future changes. The planned moveset workflow illustrates the difference.

| Action | What happens | What changes later |
|---|---|---|
| Link moveset | Frostbite references the reusable Frost Warrior moveset. | Frostbite follows assignment changes in Frost Warrior except in slots with local overrides. |
| Copy assignments | Winter’s Wrath takes Frostbite’s current assignments, including its custom Overhead skill, as its own settings. | Editing Frostbite or its moveset leaves the copied assignments alone. Both weapons still reference the same shared skills. |
| Save as reusable moveset | Create a named, independent moveset from Frostbite’s current assignments. | The new moveset can be linked by other weapons. Creating it leaves Frostbite’s existing links intact unless the designer chooses to change them. |

Use the same assignment data and validation for all three actions. Copying an individual weapon’s assignments never makes that weapon a parent. Keep character loadouts and temporary choices out of the saved defaults.

### Inheritance across Game Lab

Choose the editing behaviour by asking how many values can occupy this particular field.

| What the designer is editing | Rule | Example |
| --- | --- | --- |
| One value | Inherit from the source or override locally. Restore inheritance for this field alone. | Frostbite's base damage or the skill assigned to its thrust slot |
| A collection | Keep inherited entries read-only. Disable or re-enable a grant locally without editing its source. Add independent local entries. | Available skills, traits, modifiers and effects |

Show where each value comes from, what changed locally and the effective result. Before restoring inheritance, show what the current source would give. Changing Frostbite must leave Great Axes and other weapons alone. Re-enabling a grant keeps local entries, subject to the normal combination rules.

For example, if Great Axes changes from 100 to 117, an inheriting Frostbite follows it to 117. A local base damage override of 100 keeps the weapon at 100. Clearly distinguish an unsaved override in an open draft from one saved on the weapon. In the Calculation panel, explain the difference and show how restoring inheritance would change the total after modifiers. A pin keeps the selected weapon in view while the designer edits its source.

These are design rules for editor reviews. The current Calculation panel still labels the two results **Last saved** and **Current weapon**. It does not yet explain the cause of the difference.

### Inherited modifiers and traits

Edit an entry where it is owned. On a weapon that inherits a modifier or trait from its type or material, show the source and keep the entry read-only. Offer **Disable** and **Re-enable** per source. Keep disabled entries in a collapsed list with a count. Re-enabling uses the source’s current settings. The weapon keeps its type throughout.

- Add an independent local modifier to increase a bonus. Edit or remove that modifier freely. Active modifiers combine according to their stacking rules.
- Treat a trait as a complete package. Disable the whole inherited grant or remove a direct assignment. Manage the trait’s contents in the trait editor. An inherited trait has no local controls for individual modifiers, effects or exposed numbers.
- Add a different trait independently. Re-enabling Frozen Edge keeps Greater Frozen Edge assigned. Both may apply if compatible. Explain conflicts without silently changing either assignment.
- Keep adding and disabling separate. Do not offer **Replace** or **Replace locally**. Ordinary property overrides such as weight still work independently.

For a Frost Dagger with additive stacking, +20% inherited and +15% local give +35%. Disable the inherited bonus and the dagger keeps +15%. If the type changes to +10%, re-enabling it gives +25%.

Existing shared entries and old assignment data can still load. The [modifier editor](modifier_editor_scope.md) creates local entries only. Test a new definition in a private draft before changing shared data.

### Try the Iron Great Axe editor

Open [Game Data](../../docs/screenshots/game-lab-weapon-library.png) and choose **Items → Item definitions → Weapons**. The [weapon list and filters](../../docs/screenshots/game-lab-weapon-choose.png) open. Nothing is selected yet. Choose **Iron great axe** to [edit with the Field Guide](../../docs/screenshots/game-lab-weapon-navigation.png). The shortcut `godot --path . tools/game_lab/game_lab.tscn -- --iron-axe` skips both choices.

- **Open Library** and **Choose a new weapon** are vertical strips on the far left. Hover to highlight a strip. Click anywhere on it to open or close its panel. Your draft, search, filters and list position stay in place.
- Choose **Pin** at the top of a panel to keep it open after selection. You can [pin both panels](../../docs/screenshots/game-lab-weapon-both-pinned.png). **Unpin** restores automatic closing on the next selection. To [compare weapons](../../docs/screenshots/game-lab-weapon-navigation-filtered.png), pin **Weapons**, open **Damage** and choose Frostbite. The editor stays on Damage.
- Choose **Field guide** to make room for explanations while a navigation panel is visible. **Restore panels** brings your previous layout back. With both panels closed the guide appears automatically.
- Click **Properties**, **Abilities** or **Additional** to fold or expand just that group. The open page stays visible. A dot marks changes even on a folded group. Pins and folds last until you close Game Lab. They are never published with the weapon.
- A dot marks a changed section. **Save draft** writes the weapon. Use **Unfinished** to review and select separate shared definitions. **Discard** asks before reverting local changes.
- Choose **Library tools** for inspection, detailed moveset controls, undo, draft review and publishing. Publishing remains separate. Opening an editor through **Edit weapon** there returns to those tools after saving.

#### Check what you’re changing

- The fixed header names the owner. Green **Local** means the [weapon assignment](../../docs/screenshots/game-lab-weapon-scope.png). Amber **Shared** means the [source definition](../../docs/screenshots/game-lab-weapon-shared-edit.png). An effect stored inside a shared trait can affect every weapon using that trait.
- Open **Scope ?** for a guide to the choices and a list of pending changes. Use **?** beside a choice for a shorter explanation. An override changes one value. A local proficiency copy stops following the whole level table. A trait variant adds a separate reusable trait. Disable or remove the original separately if both should not apply.
- Open [Shared definitions](../../docs/screenshots/game-lab-weapon-shared.png) below the navigation. Choose **Great axes** to [inspect the type](../../docs/screenshots/game-lab-weapon-inspect.png). The count includes direct and indirect links. An override can keep an individual value unchanged. Inspection alone never enables editing. Where supported, choose **Edit shared definition** and confirm the named source to edit it. Other definitions have their full editor in Game Data.
- **Apply to draft** in the type editor returns to the original draft. **Back** from a shared edit restores read-only inspection. The [pending changes](../../docs/screenshots/game-lab-weapon-pending.png) stay visible after you return to your weapon. Save once to keep everything or cancel to discard the entire draft.

#### Change a modifier on one weapon

1. Open **Modifiers → + Add modifier**. [Search for damage](../../docs/screenshots/game-lab-weapon-modifier-search.png). Choose **Base Damage** to adjust the weapon before type bonuses. Choose **Slashing damage** to adjust matching damage portions.
2. Select **Increase by percentage**, enter **10** and choose **Confirm**. On the Iron great axe, 80 damage becomes 88. The modifier belongs to the axe. A new field binding may also appear under pending shared changes.
3. Choose **Edit** and try 15%, then [20%](../../docs/screenshots/game-lab-weapon-modifier-edit.png). The comparison starts at 88 both times. It shows 92 and then 96. **Cancel** returns to 88. **Confirm** keeps 96 in the draft. Save the weapon to keep it after reopening.
4. The suggested name describes the change. Enter a custom name or clear the field to restore the suggestion. **Duplicate** creates a second independent entry on this owner. **Remove** deletes only the selected entry.
5. For Strength, choose **Wielder** and search for Strength. Character equipment and team bonuses belong in Playtest. The weapon preview excludes them. Expand the inactive count or search to add a bonus before its property is available.
6. Choose **Fixed** for one amount, **Range** for two limits, **Scaling** for a multiple of another stat or **Formula** for a calculation. You can try different methods and return to your earlier inputs while this edit stays open. **Confirm** keeps only the selected method. A range shows its average roll and requires the maximum to be at least the minimum.
7. For a trait effect, **Effects** and **Traits** share the chance, amount and duration the creator allows you to edit. Other effect settings belong to the source. Save the draft to keep your changes.

#### Manage the modifier list

Use **Group by** to organise the [list](../../docs/screenshots/game-lab-weapon-modifier-list.png) by source, property or category. Choose **None** for a flat list. Grouping changes the view only. Select a name to inspect its source without editing it.

- **Disable** keeps the entry and stops applying it. Save the weapon to keep that choice. Expand **Disabled modifiers** to re-enable it. An inherited entry follows its current source. Disable an entire trait to stop its grants.
- **Inactive** means a prerequisite is missing. For example, [disable the only source of frost damage](../../docs/screenshots/game-lab-modifier-disabled.png) and the percentage bonus has nothing to increase. Re-enable the points and both count again.
- **Remove** takes a local entry out of the draft. **Undo removal** restores that entry and keeps changes to other rows. This history lasts for the open weapon draft.

#### Choose who receives a modifier

A modifier stays with the definition you are editing. On a weapon, choose **This weapon** for its properties or **Wielder** for the equipped character. To change skills or effects, choose **Skills** or **Effects** before searching. To switch later, click the property at the top. Review the prompt if a change would clear an exception. **Cancel** leaves the open draft alone.

- Choose **All**, individual definitions, manual groups, tags or **Custom selection**. Use **Custom selection** to combine a reusable selection with other filters or slots. An individual list is edited by removing entries. In broader lists, **Exclusions** remove specific definitions, groups or tags from this rule alone.
- With multiple groups or tags, **Any** matches one or more. **All** requires every chosen group or tag. A matching skill receives each modifier once even when several groups qualify. Independent modifiers can still stack.
- The usual skill scope is **Skills used with this weapon**. Choose **All matching skills while equipped** to include independently learned skills. New weapon effects default to outgoing. New armour effects default to incoming. **Both** counts a self-targeted effect once. Incoming effects normally require the item to be equipped. Test actual events and equipment in Playtest where the game supplies that context.
- Expand [Matching skills](../../docs/screenshots/game-lab-modifier-targets.png) to check definitions, exclusions and other results. Search by name or reason. Select **Preview with** to change the example. Seeing a match does not imply a character knows that skill. A valid rule with no current matches can be saved. An incomplete rule or missing reference needs correction before publishing.

#### Manage manual groups

Open **Game Data → Organisation & Targeting → Groups → + New**. Name a group, choose one member type, describe its purpose and add members. [The group page](../../docs/screenshots/game-lab-manual-groups.png) shows the definitions that use the group. Save the draft to keep the membership. Publish separately.

For example, include Ice Nova and Shield Bash in a Battlemage group even if they have no tags in common. A skill can belong to several groups. Adding a tag never adds a member. Groups cannot contain other groups. To manage membership from a definition, use **Groups** where available or **References**. Confirming a membership change here saves the shared group draft. Follow **Used by** before changing a shared group. Remove references before deleting a group.

Use a group to decide **who qualifies**, a selection for more complex matching and stacking rules to decide **how numerical changes combine**.

#### Review a change before confirming

1. Open a [modifier row](../../docs/screenshots/game-lab-weapon-modifier-list.png). **Edit** opens the local entry. The overlapping documents duplicate it and the bin removes it. Inherited rows show their source and support disabling the whole grant. Older entries without explicit targeting retain their original recipient when you edit a number. Choose **Review and enable explicit targeting** only when you intend to change how the entry works.
2. **Calculation settings** appears when there is a relevant decision. Check the custom setting count. Reset one setting or all exceptions. Use **Compare both orders** to see how adding points before percentages differs from adding them after multipliers. Choose an order directly from the comparison. Both respect property limits. **Stacking rules** can use automatic matching, a compatible shared group or an explicit exclusion. An exclusion still follows ordinary calculation limits. **Set base** shows classification and priority within that classification. Later bonuses can still change this base.
3. **What changed?** compares against the value when you opened the editor. On an 80-point axe with a 50% frost bonus, changing 4–10 frost to 6–14 changes the total from 86–95 to 89–101. [Inspect the two changes](../../docs/screenshots/game-lab-weapon-modifier-inspect.png). The direct increase is 2–4 and the frost bonus adds another 1–2. Reopening a confirmed edit starts a new comparison.
4. **How is the result calculated?** shows sources, damage types, contributions, inactive or suppressed entries and detailed mathematics. Use **Show why** to investigate limits. Click a source for read-only inspection. Follow links and return without closing the edit. **Confirm and inspect** explicitly keeps the change in the draft before leaving for a definition. Saving and publishing remain separate.
5. Under **Scaling** a factor of 0.5 means half the stat. A formula can also read a wielder stat in place of a fixed parameter. Use **Try example values** to supply external values for both sides of the comparison. Reset individual values or all of them. Only the bindings are saved. The action or effect determines when live values are read.

#### Add frost damage to the Iron great axe

Start with the unmodified axe at 80 slashing. Open **Modifiers → + Add modifier** and leave **Applies to** set to **This weapon**.

1. **Choose the property first.** Search for **Frost damage**. Keep **Add points**. Choose [Range](../../docs/screenshots/game-lab-weapon-modifier-range.png), enter **4** and **10**, then confirm. The axe now deals **84–90** damage. The same steps work for any individual damage type.
2. **Choose the operation first.** Add another modifier. Open **Filters**, choose **Increase by percentage**, then pick **Frost damage**. Enter **50** and confirm. The frost portion becomes **6–15**. Both **Stats** and **Damage** show **86–95** before defences.
3. Remove the 4–10 addition. The percentage stays on the weapon and becomes inactive. To find a bonus like this before adding it, combine [search with category, operation and availability](../../docs/screenshots/game-lab-weapon-modifier-filters.png). Click **×** to remove one filter or **Clear all** to reset the filters and search.

**Convert damage** and **Gain additional damage** both let you choose a new destination type. Choose Frost damage first to suggest frost as the destination and the primary type as the source. On the original axe, [converting 25% of slashing to frost](../../docs/screenshots/game-lab-modifier-conversion.png) gives 60 slashing and 20 frost. Gaining 25% as frost keeps 80 slashing and adds 20 frost. Each operation reads the starting amounts once. A percentage can increase the new frost damage. A second conversion cannot use that new frost as its starting amount.

#### Edit values in Stats

1. Open **Stats** on the Iron great axe. Expand a stat by its name to see the calculation. The [example draft](../../docs/screenshots/game-lab-weapon-stats.png) starts at 80 damage. Poor Craftsmanship subtracts 5 and Heavy Hitter adds 15, giving 90. These two examples belong to the test draft.
2. Choose **Edit** on the stat to [change its base](../../docs/screenshots/game-lab-weapon-stats-edit.png). Choose **Edit** on a modifier to change only that bonus. **Confirm** updates the draft and collapses the row. **Cancel** leaves the previous value in place. Save the weapon to keep confirmed edits.
3. Check **Damage** or **Physical properties** for the same base. For a bonus, check **Modifiers** or the granting trait in **Traits**. Restore a base value by typing the inherited amount again. Disable an inherited bonus as a whole. Locked amounts and planned settings stay read-only.
4. If the axe grants **Increased strength**, expand **Wielder modifiers**. Changing +5 to +10 here updates the same assignment in Modifiers. The weapon totals exclude bonuses to the wielder.
5. Use **Overridden** to find local values. **Positive** and **Negative** keep the complete calculation for each matching stat. Use **+ Add stat** when optional stats are available. Stats supplied by a trait appear automatically.

#### Compare weapon damage in Stats and Damage

Open the Iron great axe with **80** base damage. In this example the test trait **Heavy Hitter** increases slashing by **10%**. In the trait editor choose **Increase or decrease**, select **Slashing**, enter **10** and allow local damage changes. [Damage](../../docs/screenshots/game-lab-weapon-shared-damage.png) and [Stats](../../docs/screenshots/game-lab-weapon-shared-stats.png) both show **+8** from Heavy Hitter and **88** before defences. Expand **Damage** in either window to see the calculation.

- Change the weapon’s base using **Base Damage** or the **Edit** button on the Damage row in Stats.
- Choose **Edit** beside a bonus to [change only this assignment](../../docs/screenshots/game-lab-weapon-damage-trait-edit.png). Confirm 20% and check for **96** in both windows and 20% on the assigned trait. Restore the inherited percentage or type 10 again. Other bonuses stay in place.
- A modifier targeting the weapon’s **Base Damage** applies first. With +10 points, [the modified base is 90](../../docs/screenshots/game-lab-weapon-shared-calculation.png). Heavy Hitter now adds 9, for **99**. A modifier targeting the wielder, such as a local **Increased strength**, stays under **Wielder modifiers** in Stats. Its effect on an attack depends on the character and skill.
- A trait or [direct modifier](#add-frost-damage-to-the-iron-great-axe) can introduce a damage type. Conversion and additional damage use the same starting amounts. When conversions exceed 100% of one type, both windows show the adjusted result. For 50%, 50% and 25% of 80, the three transfers are 32, 32 and 16. Removing the third restores 40 and 40.

These examples use isolated drafts. The weapon preview excludes character bonuses, attack conditions and the target’s defences. Penetration remains separate in Damage.

#### Damage origin

The shared [damage calculation](../../game_data/damage_parts.gd) retains each portion’s original and final types. Expand Damage to inspect the portions and the bonuses that applied.

1. Establish the starting amounts by damage type after base changes and before damage-type percentage bonuses. Every conversion and gain reads these same amounts. Conversion moves damage out of the source. Gaining additional damage leaves the source intact.
2. Keep the original and final types of each portion separate until bonuses have been applied. A portion of slashing damage that becomes frost qualifies for physical and frost bonuses. Frost that started as frost only qualifies for frost and broader bonuses that cover it.
3. Add eligible percentage increases by default. Count each modifier application once per portion, even when it matches both types. An **All damage** bonus of 20% adds 20% to that portion. Independently granted bonuses still follow the stacking rules.
4. Neither converted nor additional damage becomes a new input for gains or conversions in the same calculation. Reordering entries must leave the result unchanged.
5. Apply defences and resistances to the final damage type. Frost gained or converted from slashing faces frost resistance. Its slashing origin does not subject it to physical armour.

**Frostbite example.** Start with 80 slashing and 10 frost. Give Erik +50% physical and +50% frost damage. Compare these two alternatives separately, before defences.

| Rule | Slashing after bonuses | Original frost | Frost from slashing | Total |
|---|---:|---:|---:|---:|
| Convert 50% of slashing to frost | 40 × 1.5 = 60 | 10 × 1.5 = 15 | 40 × (1 + 0.5 + 0.5) = 80 | **155** |
| Gain 25% of slashing as additional frost | 80 × 1.5 = 120 | 10 × 1.5 = 15 | 20 × (1 + 0.5 + 0.5) = 40 | **175** |

In the expanded calculation, show the starting amount, original and final types, applicable bonuses and result for each portion. See the [verification checklist](refinement_checklist.md#verify-damage-origin).

#### Try the weapon settings

1. In [Physical properties](../../docs/screenshots/game-lab-weapon-physical.png), select or create one material. It supplies durability and scales type weight and base damage. Entering the inherited amount again restores inheritance. An existing override stays fixed while its base changes. Set a project icon and model under [Identity](../../docs/screenshots/game-lab-weapon-identity.png). The minimum price sums material and trait values. Add a bonus to raise it.
2. In [Skills](../../docs/screenshots/game-lab-weapon-skills.png), expand **Thrust**. The Great Axe moveset assigns **Shaft bash** here. Choose **Empty**, select **Shaft bash** again or reset the assignment. The dedicated Bash animation and its variations stay available. Expand **Overhead**, disable it and restore its availability. Compare the assignment with **Additional granted skills**, which expands the pool without filling a slot. Check inherited and locally authored conditions under **Requirements**.
3. In **Effects → + Add effect**, choose an assigned trait, create a new trait or search for a trait that already grants the effect. Try **Create a new trait with this effect**, enter **Executioner**, continue and link **Second wind**. Its on-kill reward adds 10 stamina to the wielder. [Expand the effect](../../docs/screenshots/game-lab-weapon-effects.png) to inspect its source, trigger and explanation.
4. In [Traits](../../docs/screenshots/game-lab-weapon-traits.png), edit only the numbers the trait exposes or create a variant to change its contents for this axe. A variant keeps links to shared effects and copies owned effects independently. Editing a shared definition affects other users when saved. Try assigning a second trait linked to the same effect. [Expand the grouped row](../../docs/screenshots/game-lab-weapon-groups.png) to compare both sources. Search and filters apply to one source at a time.
5. The weapon type supplies one physical damage type. Inspect the [damage breakdown](../../docs/screenshots/game-lab-weapon-damage.png) after adding a trait. In this example, 30% additional frost damage from 80 slashing gives 24 frost and 104 total. A percentage bonus needs matching damage. Conversion takes points from the selected source.
6. **Damage → Penetration from traits** lists each source. Click its name to open the assignment. To create **Armour Piercer**, open **Traits → + Create trait**, then set **Defence to ignore** to **Armour**. Set a percentage, points or both. A trait such as **Winter edge** can instead match its frost damage, add frost penetration and grant Freeze. Expose the numbers to let individual weapons change and reset them separately. Disabling the last grant removes all three benefits.
7. In [Impact](../../docs/screenshots/game-lab-weapon-impact.png) or [Defence](../../docs/screenshots/game-lab-weapon-defence.png), open a row to see its meaning and where the base value comes from. **Change** is the difference between the weapon’s base and total. Follow a contributing trait or modifier to inspect it. **Back** restores the open explanations. Both overviews are read-only. Manage assignments under **Traits** and **Skills**.
8. Expand the [impact calculations](../../docs/screenshots/game-lab-weapon-impact-help.png) for an example of a move changing stagger time. The shared impact score, interruption, structural damage and knockdown are planned. The [defence explanations](../../docs/screenshots/game-lab-weapon-defence-help.png) cover block, parry, dodge and the distinction between percentages and percentage points. A rating alone grants no action. Use Playtest to check an attack against a target.

Older direct penetration values load as Armour piercing traits. The old percentage and points can have different origins, so they migrate independently. Opening the editor leaves the files untouched. Save to persist the converted links. The breakdown shows the weapon’s sources before any target-specific defence calculation.

The screenshots use isolated example data. No character bonuses are included. The damage breakdown and asset preview are for authoring. Wear, equipment checks, progression unlocks, new combat events and standalone statuses still need gameplay support. The existing Modifiers editor remains available. Older direct weapon effects remain visible.

Run `godot --headless --path . --fixed-fps 60 --script tests/game_lab_weapon_design.gd` to repeat the isolated test. For screen captures, replace `--headless` with `--rendering-method gl_compatibility --resolution 1280x720` and append `-- --screenshot`. Images go under `.godot/`.

### Create a weapon family

Use search, wielding and combat method together in [Weapon types](../../docs/screenshots/game-lab-type-filters.png) or **Weapons**. A type that supports both grips matches either grip filter. The weapon list also filters by type, including its descendants. Try this example on a feature branch.

1. Open **Game Data → Items → Base types → Weapon types → + Create weapon type**. Choose [how it is held and used](../../docs/screenshots/game-lab-wielding.png). Select both grips if the weapon can be used either way. Pick at least one combat method. Choose **Next**, name the type **Sword** and leave the parent empty.
2. Choose **Open type editor**. Select a group on the left and change its settings in the middle. The guide on the right explains each value. Set base damage to 40. In **Skills**, choose a shared moveset or link a skill. In **Animations**, check its motion and choose a variation where available. Use [**+ Property groups**](../../docs/screenshots/game-lab-property-groups.png) to show or hide optional settings. Hiding a group keeps its values. Click **Save weapon type**.
3. Planning several scimitars? [Create another type](../../docs/screenshots/game-lab-weapon-type.png) called **Scimitar** and select **Sword** as its optional parent. Your grip and combat choices take priority. Save the type. For a single unusual sword you can skip this step and use Sword directly.
4. Choose **Weapons → + Create weapon**. Point to a type in the [filtered picker](../../docs/screenshots/game-lab-new-weapon.png) to preview its stats, skills and rewards. Click **Scimitar** to open [Identity](../../docs/screenshots/game-lab-new-identity.png) and name the item **Iron Scimitar**. Creating a missing type from this picker opens the new weapon editor as soon as you save the type.
5. You can keep all inherited settings or change any group in the [weapon editor](../../docs/screenshots/game-lab-weapon-editor.png). Try increasing damage to 45. **Create weapon** applies all groups together. Now change Sword damage to 42. The [individual weapon](../../docs/screenshots/game-lab-weapon-summary.png) keeps 45 until you choose **Restore base** on its damage field. It then follows the family again.

**Cancel** discards the current editor session. Each saved weapon or type is one **Undo** step in the editor. A type saved while creating a weapon remains available if you cancel the weapon. Choose **Save all** after Undo or Redo to keep that change.

The preview still uses the great axe rig. Grip and method choices help organise the editor. Fields marked **Design data**, such as durability and spell power, are stored for future gameplay systems.

## Set up proficiency rewards

**Current workflow.** Skill pools still supply candidates and weights. The [planned shared random selection system](selection_and_targeting.md#shared-random-selection) will let each reward rule set its own chances independently of AI preferences.

Open **Game Data → Abilities → Proficiency** or run `godot --path . tools/game_lab/game_lab.tscn -- --proficiency`.

1. Select [Standard weapons](../../docs/screenshots/game-lab-proficiency.png). Try **Generate example** with a score of 10 for one random skill or 90 for three. This preview uses the profile’s pool. The preview in a weapon editor also checks the weapon’s own pool and excludes moves it already has.
2. Choose **+ New** for a fresh profile or **Duplicate** to start with an existing one. In [Edit profile](../../docs/screenshots/game-lab-edit-profile.png), select a level on the left. Give it a name, minimum score and number of random skills. Add levels between the existing scores or above the top one. The first level starts at zero. Only the highest level reached grants rewards. Add guaranteed skills to each level that should grant them.
3. In [Game Data → Abilities → Skill pools](../../docs/screenshots/game-lab-skill-pools.png), create a pool or choose one. Use **+ Link** to add eligible skills. A weight of 80 gives a skill twice the chance of a skill weighted 40 on the next draw. Zero excludes it. **Reset** follows the parent pool or the skill’s AI weight. A skill can appear in multiple pools. The main pool takes priority, followed by extra pools in the displayed order. Each skill can be granted only once.
4. Choose **Weapons → Iron great axe → Proficiency**. The weapon follows its type until you pick another profile or pool. A weapon pool replaces the profile’s main pool. Extra pools still apply at their chosen levels. To change shared levels, open **Shared definitions**, inspect the profile and confirm **Edit shared definition**. [Customise locally](../../docs/screenshots/game-lab-weapon-rules.png) copies the full level table for this weapon or type and descendants that follow it. **Restore inherited rules** removes the copy. **Restore base** separately resets the profile or pool selection.
5. Apply changes in the level editor, then **Save weapon** or **Save weapon type** to commit all changes made from that editor together. **Cancel** in the weapon editor discards the entire session, including staged profile changes. The editor saves the weapon and its changed profiles together.

Under [Characters → Proficiency](../../docs/screenshots/game-lab-type-scores.png), set a score from 0 to 100 for each exact weapon type. A new type starts at zero even if it inherits its moveset from another type. Erik can train Great axes to 95 while Heavy great axes stays at 10. Iron great axe and Frostbite both use his Great axes score. To give Frostbite different rewards, choose a profile and pool on that weapon alone. A separate mastery track for individual weapons remains an idea.

## Browse and assign great axe animations

Open **Game Data → Abilities → Animations** or start the scene with `godot --path . tools/game_lab/game_lab.tscn -- --animations`. Search for a motion or filter by category. The [library](../../docs/screenshots/game-lab-library.png) groups 16 existing controller variations into light attacks, heavy attacks, secondary attacks and defence. Select a record to see its ID, underlying controller, timing and linked skills and weapons. Renaming a record keeps its ID. **Preview in Actions** shows the shared motion. The animation button in Actions returns to that record.

1. Choose **Weapons → Iron great axe → Library tools → Moveset → Heavy attack**. Under **Animation**, pick **Heavy diagonal**. Under [Animation variation](../../docs/screenshots/game-lab-variation.png), pick **Explosive diagonal**. Each playback uses this fixed choice.
2. Select **Heavy overhead** instead. It has a single version, so the variation list disappears. Damage, cost, effects and explicit phase changes stay with the skill. Check the grip, weapon path, hit window and next attack after changing a motion.
3. **Restore base** beside the animation removes just this choice. In **Skills**, a change updates every inheriting user of the skill. **Weapon types** sets a family default, and **Weapons** sets a local exception. **Save as draft** keeps the result for later sessions.

Importing a version 1 draft adds the extra built-in variations to the converted resources.

### Register a variation or plan a new clip

- For different timing on an existing motion, select **Duplicate**, give it a name and edit the phase values. Alternatively, select **+ New**, choose a family and an existing style and click **Register variation**. An unassigned record cannot be previewed or equipped. The new variation appears in the corresponding skill and moveset lists.
- For a new motion, open the [creation guide](../../docs/screenshots/game-lab-guide.png) with **Create animation**. Edit the suggested request and use **Copy animation request** to take it to Codex. The guide uses the selected motion ID and the current test weapon.
- In Blender, use `player/human.glb` as the skeleton reference. Author a separate Action. Check the contact pose, both hands and the feet. For a heavy diagonal, compare the last pose with the start of the underhand swing. Export the selected Action with its skeleton to a new GLB under `animations/humanoid/great_axe/<category>/`. Verify the imported tracks on the player skeleton in Godot.
- A new GLB needs code to bind its tracks to the rig. Add its controller mapping in [motions.gd](../../game_data/motions.gd), its stable definition and timing in [defaults.gd](../../game_data/defaults.gd), and connect playback in [bridge.gd](bridge.gd) and the corresponding rig controller. Check Actions, Combos and Playtest. This beta uses existing controllers only. Publishing still uses the game's original three attack directions and supported stats and timings.

## Try changing one axe and a whole family

1. Open **Game Data → Items → Item definitions → Weapons → Executioner’s great axe → Library tools → Moveset**. Select **Heavy attack**. The weapon deals 180% of its 120 base damage, spends 30 stamina and has a 20% chance to cause bleeding. The axe trades Shaft bash for Execution.
2. Select **Edit base** to reach **Heavy great axes**. Change Preparation to 250 ms, then use **Back**. The axe inherits the new time and keeps its damage, stamina and bleed rules. Iron and steel axes belong to another branch.
3. Type **140** in Damage to make this weapon’s Heavy attack deal 140% of its base damage. **Restore base** removes the local value and follows future changes again. Hover over the field to see which other weapons follow it. An older draft can show **Saved rule**. Its calculated value is shown and the rule stays intact until you change that field. Modifiers and effects still offer arithmetic operations.
4. **Replace** assigns another skill to a slot. **Remove** hides it on this branch. **Restore slot** drops that local change. **Detach** copies the effective skill and freezes the six phase lengths. Linked animations, modifiers and effects can still be shared. **References** shows incoming and outgoing links. A definition in use must be unlinked before deletion.
5. Use **Preview** to check the animation and stamina timeline. In **Playtest** turn off unlimited stamina and dummy health to see the costs and damage. Use **Tuning** for the detailed combat and NPC editors. See the [beta controls](../combat_lab_beta/README.md) for movement and camera controls.

Open **Extend** or **Full screen** and hover over a property for its meaning, source and base value. The test weapon appears in the footer. Select a weapon that belongs to a type to test its inherited values.

## Choose what Actions edits

- From **Actions**, select **Weapons → Great axes → Iron great axe**. Click a move or choose **Edit weapon**. You can also choose a weapon and move under **Game Data → Moveset** and click **Open in Actions**.
- To edit a family, choose **Change**, select **Great axes**, leave the weapon blank and click **Edit shared type**. Check the names in the preview first. The type supplies defaults to its descendants. A local value takes priority for that field.
- Expand a group or search by name, group or status. **Inherited** follows a parent, **Changed** has local edits and **Local** is an added or replaced skill. Heavy attack and Execution on the Executioner’s great axe can use the same clip and have different timings. Removed actions stay in the Game Data moveset for restoration.
- **Save changes** writes the edited definitions to project files. **Cancel** returns to the last applied values. **Save all** in Actions applies pending changes and writes all open edits to the project. Use **Game Data → Moveset → Restore slot** to drop all local changes to a slot, including timing and cancellation. Restoring a locally added slot removes it.
- Phases, hit and combo windows and cancellation settings follow the selected action. Opening a shared skill or animation directly edits its shared motion. The global input buffer remains under **Game Data → Mechanics → Combat rules**. Preview speed and grip stay in local lab settings. The standalone Combat Lab beta keeps its own preset controls.

## Build a character

- In **Characters**, select Gruk and choose **Inspect**. Orc and Strong each grant five Strength. Carry capacity becomes 20 + 3 × 20 = 80. Switch to 20% health to inspect the conditional Berserker speed bonus.
- Equip the Ring of Endurance to get 10 stamina on a successful parry. Unequip it to remove that benefit. An effect linked through several sources is triggered once per event. Distinct modifiers from separate equipped sources can stack.
- Choose a consumable and press **U** during Playtest. Try a health potion after taking damage or use the potion of haste for a four-second speed boost. The lab permits repeated use without managing an inventory.
- **Generate fighter** copies the selected template, chooses a seed and personality, and draws techniques without replacement from its proficiency pool. Set the [equipped type’s score](../../docs/screenshots/game-lab-character-proficiency.png) just below Weapon on the character template. Without a profile or local rules, the weapon grants no extra skills. Generated skills stay with that fighter. Editing a profile affects future draws. In Sparring the template supplies the player's axe and pools. Its behaviour settings tune the opposing knight. An explicit behaviour profile takes priority over the blend of weapon, class, subclass and race. Personality adjusts pressure, reaction, accuracy and parry.
- **Game NPCs** opens the separate catalog of game actors. Combat templates share the Warrior preview rig. They do not spawn new actors in the world.

## Stats on weapons, characters and skills (RPG-154)

Open **Game Data → Items → Item definitions → Weapons → Frostbite → Library tools → Stats**. The tab shows Base Damage and Weight straight away. It reads the existing properties, so opening the tab creates no data. Select **Erik** and **Heavy** in Attack preview. The current library starts with 100 weapon damage, 0% Bonus Damage and a 100% Heavy attack costing 24. Erik keeps his steel great axe.

1. Choose **+ Add modifier**, then **Wielder → Bonus Damage**. Increase by 20 percentage points. At 100 base damage and zero previous bonus, Heavy previews 120 damage. The weapon still has 100 base damage.
2. Choose **Weapons → Base Damage** for a separate item bonus. Confirm each entry and remove local entries independently.
3. Edit a base locally to see its override. **Reset** or entering the inherited value restores inheritance. Use **Disabled or inactive** to inspect retained settings, restore a disabled stat, keep an optional stat locally or discard a change. Removing a source preserves a local override for its return.
4. Save the drafts you want to keep. **Save all** includes newly created rules and any corrections. Use the normal review and publication flow for game changes. The example bonus is absent from the shared library.

### Define a stat

In **Game Data → Core → Stats**, create a definition. Use **Properties** for the design note, category, unit, default, base limits and permission to modify it. **Stat rules → Who can use this stat?** controls availability independently by kind. New custom stats start Universal on Characters, including existing and future characters. Custom stats need a rule that uses them before they affect gameplay.

| Mode | How an owner gets the stat |
|---|---|
| Universal | Every compatible owner receives it automatically. Individual owners cannot remove it. |
| Optional | Use **+ Optional stat** once or inherit it. Set Weapons and Weapon types to Optional to add it to Great axes and choose **Require** for the family. |
| Granted | On a trait or perk, choose **+ Grant a stat**. Optionally supply a base and make the grant required. |
| Incompatible | The stat is unavailable for that kind. Review any existing local assignments before publishing. |

Several grants share one value. Equal bases agree. If bases differ, choose a source or enter a local value. **Number and inheritance** controls inheritance, local overrides, step size, display precision, rounding and optional effective limits. Base limits validate authored values. Effective limits apply after modifiers and rounding. The preview reports unused excess. Existing character stats retain their earlier effective limits until edited.

Use **Affected entries** to inspect a shared change. **Fit to limits** moves an out-of-range value to the nearest allowed value. Fix one entry or the group. You can also scale the values before applying the limits. Review the proposed values before applying them. Correct inherited values at their source. Invalid drafts stay editable. Publication checks the combined result and can suggest including corrected owners. Selecting and confirming that group remains a separate decision.

**Define shared stat…** binds a numeric property to shared rules. The original property continues to store the base. Existing schema limits still apply. The linked field, character calculations and supported lab combat inputs use the same [owner resolver](../../game_data/stat_owners.gd). Richer condition checks, temporary calculations and stacking profiles have separate checklist steps.

### Conditional bonuses

**Agreed design for Game Lab.** A modifier describes a numerical change. Its source determines when it applies. Keep activation conditions off both the modifier definition and the link that assigns it.

| What should happen? | Where the rule belongs |
|---|---|
| Frostbite always adds 10% damage while in use. | Attach the modifier directly to the weapon. |
| Erik deals 20% more damage against a Chilled target. | Put **Target is Chilled** on the **Cold Blooded** trait. Give the trait a +20% damage modifier. An 80-point hit becomes 96 against that target. |
| Erik recovers 10 stamina each time he hits a Chilled target. | Use the **On hit** trigger. Put **Target is Chilled** on the effect that restores stamina. |
| After a qualifying hit, Erik deals 20% more damage for five seconds. | Have the effect apply **Frost Fury** to Erik. The status owns the five-second duration and supplies the +20% modifier. It can outlast Chilled. |

A trait can grant properties, modifiers and effects. Its optional activation condition gates the whole trait. Without one, the trait is active while granted. Each effect still waits for its trigger and checks any condition of its own. A trigger identifies an event. A condition alone never performs an action.

Add a numerical bonus directly or bundle it with other changes in a trait. For example, **Frozen Edge** grants 4–10 frost damage. A +50% frost modifier changes that range to 6–15. Remove Frozen Edge and the modifier stays inactive unless another source supplies frost damage. Traits and modifiers share numerical range support. The system using the range decides when to roll.

New modifiers have no condition control. A selection containing an activation condition cannot be used for a new modifier. Existing legacy conditions remain readable. [General trait activation and conditional groups](refinement_checklist.md#verify-conditional-bonuses) are planned for the trait editor.

### Which stats accept modifiers

**Current beta.** Open **Game Data → Core → Stats**, select the stat and find **Modifiable** under **Properties**. This setting belongs to the shared stat. Check **Affected owners** before changing it. It controls gameplay modifiers independently of whether a designer can edit the base or override an inherited value.

For example, give Erik a trait that adds two to **Max Stacks** on a stackable effect applied by Frost Nova. With a base of three, the effect can reach five stacks. Turn **Modifiable** off and the same hits reach three. Turn it back on and the trait can raise the limit to five again. The authored base stays at three.

**Agreed design.** Make suitable numerical gameplay properties available through the existing stat and modifier system. Reuse its ownership, targeting, formulas, inheritance, validation and inspection where applicable. Follow the [conditional bonus rule](#conditional-bonuses) for activation. Offer three choices and show the effective setting.

| Choice | What happens |
|---|---|
| Automatic | Follow the property's default. Suitable gameplay values accept modifiers by default. |
| Allowed | Explicitly accept eligible gameplay modifiers within the applicable safety limits. |
| Locked | Ignore modifiers from every source, including traits, equipment, buffs, curses and forced base replacements. |

A lock applies to the targeted value. Other bonuses from the same trait still work. Keep the modifier attached and show **Inactive · Stat locked** in the designer preview. An ignored attempt causes no value change or value-change reaction. After unlocking, recalculate using eligible modifiers. Resetting to **Automatic** restores the default.

The beta currently has an on/off switch. Publication validation can also reject an existing modifier targeting a locked stat. The [Phase 1 and 2 audit](refinement_checklist.md#phase-1-and-2-audit) tracks the change to treat an otherwise valid modifier as inactive while locked and preserve existing settings.

## Stacking groups (RPG-166)

Use a group when several changes to the same stat should compete or share a limit. A fire reaction belongs on a trigger. The number of times Chilled can stack belongs on the status. A group decides how the resulting Chilled slow interacts with Frostbound.

### Try Frostbite and Ice Nova

1. Open **Game Data → Mechanics → Stacking groups → + New** and call it **Movement Slows**. The suggested preset keeps the strongest slow at full strength. Each additional slow applies at 25% of its normal strength. The suggested maximum is 60%.
2. In the [example preview](../../docs/screenshots/game-lab-stacking.png), Frostbite applies three Chilled stacks at 15% each. They add up to 45%. Ice Nova supplies one 40% Frostbound slow. The extra slow adds 10 percentage points, so the total is **55%**. The example starts at 100 movement speed and ends at 45. These are editable examples. They do not add skills or change the saved axe.
3. Change the additional strength to 50%. The uncapped slow reaches 65%. The preview shows the 60% cap and the original result. Reset just that field. Limit the group to two different slows and add Frozen Ground at 50%. Frostbound now drops out. Disable Frozen Ground and Frostbound counts again.
4. Expand **Example settings**. Try **Remaining percentage** under Chilled. Three applications leave 85% × 85% × 85% of the original speed. Chilled now supplies 38.5875%. Frostbound wins at 40% and Chilled adds about 9.65 points. Check the result under **Show calculation and limits**. Set a target to include that character's group modifiers. The preview does not run combat or timers.
5. Use **Compare presets** for other approaches. Each button copies starting values. Switching warns before replacing edits. The preset's name and specific settings are saved. A linked formula follows edits to its definition. A local expression stays with this group.
6. Review **Affected effects** before applying. A broad movement rule can include the existing Freeze effect. **Apply to draft** creates one undo step. **Cancel** drops the editor's changes. **Save** persists definitions. [Review and publish](#publish-one-definition) separately. Example inputs, temporary toggles and the preview target never enter the saved group.

### Decide which effects count

- In **Core → Effects**, use **Automatic** to follow matching rules, choose one compatible group manually or choose **Excluded**. Create a group inline to suggest the effect's stat, units and direction. If a group already applies, **Create separate group** compares the same examples under both sets of rules. **Keep existing group** discards the proposed group. Applying the new group links this effect to it. Return to **Automatic** to clear that assignment.
- Only ongoing flat or percentage changes with a duration and no tick interval can enter these groups. A flat change on a percentage stat is measured in percentage points. A Percent operation scales the base. Keep those calculations separate. Immediate pool changes, periodic damage, final-stage adjustments and unmatched effects keep their existing paths.
- Under **Match**, narrow by tag or a reusable [Effects selection](#shared-selections-rpg-163). A direct definition match takes precedence over a broader selection. A selection narrows further than a tag alone. Higher matching priority resolves equal specificity. Unresolved ties can be saved in drafts and block publication. Manual assignment bypasses the tag and selection filters while retaining compatibility checks.
- **Matching priority** chooses a group. **Stack priority** on an effect orders eligible values inside a group when you choose **Highest priority**. Zero for the count means unlimited. Use Advanced for additional sort keys. Stable IDs break remaining ties. The four single-winner methods choose one automatically. The clock stays with each effect.
- **Use matching effects** loads editable copies of the current matches. Enter one example per distinct slow. For arrival order, higher numbers mean later applications. Saved comparisons use the same sample values. At runtime the [shared calculation](../../game_data/stack_math.gd) accepts one effective strength per active entry. Existing continuous effects sum their current copies first. Independent status rules and repeat-hit reactions belong to [Step 14](refinement_checklist.md#status-stacking-and-reapplication).

### Configure calculations and limits

**Boost strongest** increases the strongest value by a share of itself. A 40% slow boosted by 20% becomes 48%. **Reduced additional values** takes a share of each weaker value. At 25% strength, another 20% adds five points to 40%, giving 45%. **Remaining percentage** applies to what remains, giving 52%.

Use **Edit as a custom formula** to start with the current calculation. In a local expression, `x` and `total` mean the selected total. Available names include `strongest`, `weakest`, `others` (total excluding one strongest), `average`, `count`, `oldest`, `newest`, `remaining` (the combined reduction using remaining percentage) and `rate` (additional strength). For example, `strongest + others * rate / 100`. A linked [formula](#formula-engine-rpg-162) receives the total as x and the corresponding values for declared parameters with those names. Other parameters retain their defaults. Empty groups produce zero. Use matching units and non-negative strengths.

On a compatible source such as a trait, choose **Stacking groups** in the modifier editor, then a cap, maximum count or additional strength. Choose the specific group or use **All**. Per-setting permissions appear under **Advanced settings**. Automatic allows changes. A locked field ignores modifiers. Safety bounds apply last. A finite count rounds to at least one. Use a fixed override to set a specific count on an unlimited group. A character's own bonuses can affect their outgoing effect values. Group settings come from the affected target. Cooperative changes must be supplied explicitly in that target's context. A group never uses an attacker's private limit automatically.

## Shared selections (RPG-163)

A selection answers “Which entries qualify?” Use one when several modifiers need the same filter or when you want to rank matches. For a single attack you can still pick the attack directly.

### Try it with Frostbite

1. Open **Game Data → Organisation & Targeting → Selections → + New**. Name it **Winter attacks** and choose **Skills**. Choose **Specific** and add **Heavy attack** without descendants. The [selection preview](../../docs/screenshots/game-lab-selections.png) shows the rank of each selected skill and why others were skipped.
2. Try **Custom** to include both definitions and tag groups. A match through two routes still counts once. A child can qualify through an inherited tag even if you chose its parent as an exact match. Exclude the child to keep it out regardless of tags.
3. Optionally require a **Condition** or a **Numeric filter**, such as Cost of at least 5. Add Cost under **Priorities** and choose **Highest first**. Set **Limit** to **1** to keep the most expensive qualifying skill. Use **Up** to reorder tie breakers. Equal values fall back to stable definition IDs. **0** keeps all matches.
4. Return to Heavy attack alone. Choose **Apply to draft**. Open Frostbite's [modifier editor](#target-one-attack-rpg-156) and give **Skills → Damage Scale** a 20% increase. Choose **All** for the modifier's own scope and **Winter attacks** under **Selection**. Check Erik in Stats. With the original example values, Heavy goes from 100 to 120 and Light stays at 60.
5. Apply the modifier, then **Save** the draft. Review **Used by** before editing a shared selection. [Publish](#publish-one-definition) the intended changes and required dependencies together. An incomplete draft can remain unpublished.

### Keep a change on one modifier

Choose **+ Local selection** inside a modifier to start privately. **Make reusable** creates a named entry and links it to that modifier when you apply the modifier. **Inspect / adjust** on a shared selection changes only this use. Reset an override or enter the inherited value again to follow the shared setting. **Reset all** restores the whole link. **Cancel** discards the open editor's changes. Cancelling the owning modifier also discards a pending promotion.

### Read the result

- Choose Skills, Characters, Weapons, Armour or Effects. Numeric filters and priorities read inherited values before modifiers. **Automatic** currently uses **Base** so a bonus cannot qualify itself.
- In a linked condition, **Source** is each candidate. The standalone preview has no actor or live target. A required fact that cannot be resolved shows as **Unavailable** and cannot pass through negation.
- A modifier with a limit ranks the entire library of that kind. A skill outside Frostbite's moveset can take first place. Activation, sources, slots and the modifier's own restrictions still have to pass. Skipping the winner leaves the slot unused. Draft and published libraries may contain different competitors.
- These are definition matches. See [the twelve decisions](selection_and_targeting.md) for active contributions, targets in the world and other later work.

## Target one attack (RPG-156)

Open **Game Data → Items → Item definitions → Weapons → Frostbite → Modifiers → + Add modifier**. Choose **Skills → Damage Scale**, then **Increase by percentage** and enter **20**.

1. Under **Which skills?**, choose **Specific skills**, then **+ Add skill → Heavy attack**. Inspect the matching count. A specific definition follows the skill. A slot follows whichever skill fills it.
2. **Confirm** adds one local grant to the draft. **Cancel** discards the proposed amount and any new binding. Undo reverses a confirmed owner edit.
3. Choose **Stats**, Erik and Heavy. Expand **How modifiers change this stat** to switch individual grants off and on for comparison. At the original 100 base damage and Erik's 0% bonus, the result is 120 damage at the same 24 stamina cost. Compare Light attack at 60 and Steel great axe Heavy at 100. Previewing a weapon leaves Erik's equipment intact.
4. Save the draft to keep it. Review affected definitions before publishing. The example uses an isolated copy. The project still contains the original axes.

### Selection and activation

- **Specific skills** selects individual definitions. Use **Custom selection** to include a move slot. An exact skill stops matching when replaced. A slot keeps matching its replacement. Weapon and armour types start with descendants included. Individual definitions start exact. Toggle this on the selection.
- **Tags** combines tags inside a group with ANY or ALL. Matching one group is enough. **Custom** also accepts definitions and slots. Exclusions win. Each grant counts once regardless of how many selectors match. Independent grants can contribute separately.
- **All** must be deliberate. Empty restricted selections remain incomplete drafts. A valid selection with no current matches can publish. Future matches follow the rule. A missing referenced definition requires correction. Review the gained and lost target lists in the publication impact preview.
- Use **Applies to** and the [targeting controls](#choose-who-receives-a-modifier) to choose matching definitions and scope. The source determines when the modifier is active. Put conditional passive bonuses on traits when trait activation is available.
- For a percentage stat, adding 10 percentage points takes 20% to 30%. Increasing by 10% takes it to 22%. The operation menu also offers multiplication, fixed values and bounds.
- An empty restricted selection remains an incomplete draft. Check matching definitions before saving.

### Shared and local modifiers

Create modifiers on their owner. A weapon type supplies a bonus to its descendants. A trait can provide the same benefit to unrelated owners. Reuse formulas and selections for shared calculation and targeting rules. There is no separate modifier menu, promotion or cross-owner copy.

A compatible modifiable stat appears in the picker automatically. The three starter modifiers and their four assignments were removed from the working library. The [test fixtures](../../tests/game_lab_modifiers.gd) use independent drafts and temporary publication paths.

### Outstanding work

Use **Flag** on a definition, or the flag control beside an editable property. The header count opens that definition's flags. **Work** opens the [project overview](../../docs/screenshots/game-lab-work.png). Search by text, filter by category, inspect blockers or group by requested resource.

- A **Reminder** has a note and an optional publication block. Resolve it manually.
- A **Missing prerequisite** specifies a typed link, a proposed resource name and a description. It blocks publication by default. For example, request a condition for a local modifier on Frostbite. An actual frozen-status check depends on future condition and status support.
- **Create** opens a separate draft prefilled with the request. Save it to see matching requests. **Link existing** offers compatible definitions. Requests with the same resource kind and name are grouped. Select destinations, review replacements and choose **Link selected**. Skip leaves the request open. Alternatives with different names can be linked explicitly.
- Linking updates the selected drafts together. **Undo** restores the prior links and requests. Save the affected drafts or use **Save all** to persist changes. Removing a flag never bypasses mandatory property validation.
- Flags live on working definitions and travel with those files through Git. They are shared without designer accounts and excluded from publication. Duplicating a definition starts with no work flags.

### Current limits

Targeting supports character, weapon, armour, skill and effect stats. The modifier editor previews draft values and temporary examples. Check characters and attacks in Playtest. Playtest consumes its existing combat inputs. Published gameplay still reads the bound axe's supported moves and timing. A new stat needs a game consumer to affect gameplay. Inventory and drawn-weapon states, independent statuses, unified temporary calculations and stacking profiles remain future work.

## Condition editor walkthrough (RPG-206)

[Find Strength](../../docs/screenshots/game-lab-condition-search.png) · [Edit Frostbite](../../docs/screenshots/game-lab-condition-compact.png) · [Compare with Erik](../../docs/screenshots/game-lab-condition-comparison.png) · [Edit a group](../../docs/screenshots/game-lab-condition-groups.png)

### Give Frostbite a requirement

These numbers are examples. Open **Game Data → Items → Item definitions → Weapons → Frostbite → Requirements**. Choose **+ Add requirement**, search for **Strength**, then choose the character equipping the weapon. Set **At least** and **15**. A character with exactly 15 passes this check. **Above** would require more than 15. The [built-in minimums](../../docs/screenshots/game-lab-condition-list.png) stay separate. **Restore inherited** brings back disabled inherited checks and keeps local additions. Resetting a legacy replacement list requires confirmation.

**When unmet** belongs to the whole weapon requirement. **Required** describes a restriction, **Recommended** describes a planned penalty and **Informational** gives advice. **Confirm** returns to the weapon draft. **Cancel** drops this edit. **Save weapon** persists the draft. Publishing is a separate review. Leave the weapon draft unsaved when just exploring.

Choose **Edit** on that row. Raise 15 to 20, choose **Expand editor**, change it to 25 and return to **Compact view**. Choose **Try an example**, select Erik, expand **Adjust example values** and enter 18 Strength. Both sides use 18. The opening rule passes and the draft falls short by 7. Select the result to edit its requirement. **Reset** restores one input. **Reset all** clears temporary values and equipment. Closing discards the example.

### Compare properties and count equipment

- **Value to use** selects which bonuses count. Automatic uses equipped values for weapon requirements, excluding that weapon’s own bonuses in the example. For other checks it uses the current value. **Base** reads before bonuses. **Permanent** omits equipment and temporary changes. **Including equipment** omits temporary changes. Choose independently for each property.
- **Compare with → Another property** lets you select a compatible **Comparison property**. For a skill, check stamina in points against the skill’s stamina cost. Under **Adjust comparison**, choose **Multiply by** and enter 2. At 24 points per use the requirement is 48. With 30 available Erik needs 18 more. You can also use a Formula with compatible units. The example spends nothing.
- In a group, choose **+ Requirement**, **+ Group** or **+ Equipment**. Use **Select** beside two or more checks to group them. **At least one** accepts either alternative. **Exactly** counts passing requirements. **Between** includes both limits. A custom name or **Design notes** can explain your intent. Clear the name to restore the suggestion.
- For a set bonus, create a condition containing a single equipment check on the character. Choose armour, a compatible manual group or selection, then any checks each piece must pass. If you select slots, **Require occupied** also checks for empty slots. In the modifier’s scaling or formula controls, choose this count under **Input source**. At 5% per piece, three matching pieces give 15%. A formula receives 3 as its input. The equipment count supplies a number. The trait owns any activation condition.

### Review a condition safely

**Disable** keeps a requirement for later. Expand the disabled count to restore it. **Remove** detaches a local entry. **Undo** restores that change while keeping unrelated edits. Disabling the last active check in an ordinary top-level group deliberately removes that restriction. Other costs and restrictions still apply. An unfinished empty group stays unavailable. Inherited weapon requirements can be disabled on the recipient. Edit their contents at the source.

**Review** opens problems in the rule. A conflicting pair of limits or an impossible count can stay in a draft and blocks publication. **Not met** means the example failed a valid check. **Not needed** indicates an alternative when another already passed. **Cannot check yet** means information is missing. Reversing a check cannot turn missing information into success.

The [rules test](../../tests/game_lab_condition_rules.gd) and [editor walkthrough](../../tests/game_lab_condition_workflow.gd) use isolated data. See the [acceptance checklist](refinement_checklist.md#14-verify-the-condition-editor) for boundaries. Live status events, cooperative triggers, equipment changes during play and per-tick effects remain with their gameplay systems.

## Conditions and tags (RPG-157)

[Condition editor](../../docs/screenshots/game-lab-conditions.png) · [Quick preview](../../docs/screenshots/game-lab-condition-preview.png) · [Tag library](../../docs/screenshots/game-lab-tags.png)

### Try a conditional Heavy Attack

This exercise builds a reusable check for a skill requirement or effect. Passive trait activation is a separate step.

1. Open **Game Data → Core → Conditions** and create a condition. You can also choose **Edit** beside a skill requirement or effect condition.
2. Select the **All** group. Choose **+ Requirement**, then **Weapon used → Two Handed → Is → true**. Return to the group and add **Weapon used → Weight → Above → 8 kg** and **Actor → Stamina (%) → At least → 25**. Health and stamina are stored as percentages. Choose points to use the corresponding maximum.
3. Choose **Try an example**. Select Erik, Frostbite and Heavy attack. Read each result and its source. Use an existing character as the target when testing a target check. Missing subjects, absent comparison values and empty groups produce **Cannot check yet**, even under negation. To require an empty chest slot, check **Target → Armour / Chest → Missing** directly. A negative comparison against the material of missing armour cannot pass.
4. Choose **Confirm**. **Undo** restores the whole edit. **Cancel** discards the editor session. Save and review the draft separately before publishing. The example is confined to tests and screenshots.

Use **Compare with → Another property** to compare compatible values, such as Erik's Strength with the target's Strength. **Related** follows typed links. Check the existing weapon type, grip or material directly. Numeric ranges include both endpoints. **None** requires every child to be false. **Any** can succeed when one child is unavailable and another succeeds.

### Reuse and equipment

- Drag a check onto a group to move it or onto a check to insert before it. Select a group to add children. Disable entries to keep their contents. Expand the disabled count to restore them. Advanced settings include negation and a list of future features.
- Choose **Make reusable…** to name a shared condition. **Link existing** inserts a reference. **Edit locally** keeps differences by node ID. Inspect **View changes**, reset an entry or group, or reset the whole use. Inherit all follows future additions. Selected only keeps the existing selection. **Keep local changes** returns to the containing tree. **Make independent** copies the current result. Editing the shared definition affects other uses and prompts for review.
- Choose **+ Equipment** to count weapons, armour, accessories or the combined equipment list. Add checks with **Item** as the subject. An armour piece must meet all the checks in its All group to count. Combined equipment supports common tags. The weapon counts once regardless of grip. All fails for an empty collection and None succeeds. Select armour slots and require occupancy for a complete set.
- The action or effect determines when to evaluate its inputs. Modifiers show timing guidance under **Advanced**.

### Tag library

In **Game Data → Organisation & Targeting → Tags**, search by category or name. Select a tag, add a design note, assign a category or create one by entering its name. **Rename all** moves every tag in that category. Categories are labels attached to tags. They grant no gameplay behaviour. Empty applicability allows every supported kind. Review **Used by** before replacing a tag. Merging previews affected drafts, preserves the surviving UUID and supports Undo. Review and Save all before publishing changed definitions. Unpublish old references separately.

Open **Tag sources and inheritance** on a definition's Properties tab to inspect, add or disable grants. A weapon can link a material here for tag inheritance. Type and material grants can supply the same tag. Disabling one leaves the other active. A legacy replacement list keeps its previous behaviour until reset. Full weapon material calculations belong to step 18.

### What can run today

The [shared evaluator](../../game_data/condition_tree.gd) reads [typed operands](../../game_data/condition_values.gd) and [event inputs](../../game_data/condition_timing.gd). Quick preview uses definitions. Playtest samples supported actor conditions for attack costs, damage, effects and skill requirements. The dummy and world enemies have no automatic character-definition mapping. Target checks need an explicit target. The published axe can use weapon and skill data for its supported moves. It has no live actor or struck-target context at load time. Use [shared flags](#outstanding-work) for unavailable prerequisites. Independent statuses, inventory, surfaces and [interactive debugging](refinement_checklist.md#playtest-simulation-and-debugging) remain later work.

See the [calculation and publication checks](../../tests/game_lab_conditions.gd) and [editor and Playtest checks](../../tests/game_lab_conditions_ui.gd).

## Stat calculations (RPG-158)

### Try Strength scaling on Frostbite

1. Open **Game Data → Items → Item definitions → Weapons → Frostbite → Modifiers → + Add modifier**. Select **This weapon → Base Damage → Add points**.
2. Choose **Scaling**. Select **Wielder**, then **Strength**, and set the factor to 2. Under **Calculation settings → Order**, choose **After percentage bonuses and multipliers** to add the points after percentages and multipliers. With 10 example Strength and 100 base damage the result is 120. **Cancel** discards staged bindings and example inputs stay out of the draft.
3. To try character inputs, use the full stat editor’s **Attack preview** and select Erik. The weapon editor uses temporary examples. Expand **Calculation** under Base Damage. Follow **Applied** to the source and **Dependencies** to the stat definition. **Suppressed** explains competing overrides. **Inactive** includes unmatched targets, missing inputs and unmet conditions. **Formula and limits** shows the result before gameplay rounding and caps.
4. Open [**Compare modifiers**](../../docs/screenshots/game-lab-calculations.png) and exclude the new grant. The comparison falls from 120 to 100. Exclude more sources or use **Reset comparison**. **Player tooltip preview** describes the current calculation. Neither the comparison nor the character selection writes data, equips Frostbite or changes the live HUD.
5. For a permanent change, edit or remove the individual grant under **Modifiers**. Save the draft, review changed definitions and publish separately. Other owners keep their local bonuses.

### How a value is calculated

The initial base comes from the owner's resolved field or stat, including inherited values. **Set base** selects one replacement and still allows bonuses. Add flat points, sum ordinary percentages and apply the sum once, then apply explicit multipliers. Existing **Override** operations keep their fixed-value behaviour after multipliers. Final point adjustments follow. Operation limits, gameplay rounding and the stat's effective limits finish the calculation. Display precision only formats the result.

Two ordinary +20% effects on 100 give 140, even when one is temporary. Two explicit ×1.2 factors give 144. With +50%, a flat +20 gives 180 and a final +20 gives 170. Each stat is independent. A final adjustment to weapon Base Damage still precedes the wielder's separate Bonus Damage and the selected skill's scale.

- **Competing bases.** Negative wins over positive. Within a type, the strongest wins across all sources. Automatic type compares the proposed value with the original base using the stat's beneficial direction. Choose Positive or Negative explicitly when intent differs. **Force within this type** beats ordinary replacements of that type. The newest forced application wins. Simultaneous or untimed ties use stable grant identity. A suppressed effect can return while eligible. Existing effect timers continue to run.
- **Reading another stat.** Use Same owner, Wielder or Weapon. **Base value** reads the starting input. **Without temporary effects** excludes temporary effects from every stat in the calculation. **Including temporary effects** uses the current values and is the default. Add separate grants for multiple inputs. A missing input leaves the grant inactive. A circular calculated dependency blocks publication. Reading an original base breaks that dependency.
- **Precision.** Under **Stats → Stat rules → Number and inheritance**, choose the beneficial direction, display decimals, gameplay rounding and optional effective floor and ceiling. Base limits remain separate. A 115 result capped at 100 shows 15 unused.
- **Static inspection.** In **Inspect** try one ongoing effect as an active grant where available. This assumes application to the selected character, independently of trigger chance. Periodic damage and direct health or stamina events stay separate. Conditions continue to read pre-modifier inputs. The bound gameplay axe has no live character context, so a wielder-dependent grant requires a character preview. New timelines, combat triggers and the in-game tooltip remain future work.

See the [calculation checks](../../tests/game_lab_calculations.gd) and [editor checks](../../tests/game_lab_calculations_ui.gd). The [remaining stacking work](refinement_checklist.md#modifier-stacking-and-reusable-stacking-groups) includes deciding which effects combine and how a group uses a formula.

## Formula engine (RPG-162)

Open [**Game Data → Calculations → Formulas**](../../docs/screenshots/game-lab-formula-library.png). Search by name or use, such as **armour**. The list on the left counts your reusable formulas. The 14 templates on the right always open as copies. Pick one to see its purpose, a typical use, an invented example and a live result. You can try different values without typing an expression.

### Try diminishing returns

Use **Diminishing returns** when early points should help more than later ones. These numbers are invented for the example. At 100 armour you want 10% protection, so a 100 damage hit deals 90 damage. You want protection to approach 80% as armour increases.

1. Set **Armour** to 100 and **Maximum** to 80. Expand **Set protection for this example**, enter 10 and click **Calculate the rating**. Game Lab works out 700. At 700 armour the player gets half the maximum, or 40% protection.
2. Open [**Explain calculation**](../../docs/screenshots/game-lab-formula-steps.png) to see the inputs and arithmetic. Ten is one eighth of 80, so the 100 armour must represent one eighth of the denominator. The denominator is 800. Subtract the 100 armour to get the rating of 700. The result is `80 × 100 ÷ (100 + 700) = 10%`.
3. Try 300 for **Half benefit at**. At 100 armour the result is now 20%. Expand [**Graph and comparison**](../../docs/screenshots/game-lab-formula-graph.png), click **Keep this curve** and change the rating back to 700. Hover to compare results at the same input or click a point to try it. Compare up to four curves. The graph samples the selected range and leaves gaps for invalid samples.
4. **Restore original** returns to the opening values. **Cancel** discards the experiment. **Apply to draft** creates or updates a reusable definition. Saving, reviewing and publishing are separate. Check **Where used** or **References** for direct uses and uses through another definition.

### Give Frostbite a formula

1. Open the [Base Damage modifier](#try-strength-scaling-on-frostbite) and choose **Formula**. Select **Wielder → Strength** as the input. Link a shared formula or choose **Create formula… → Linear scaling**, set **Rate** to 2 and select **Use local copy**. Under **Try example values**, enter 10 Strength. The formula returns 20, which adds to 100 Base Damage for a total of 120.
2. Create shared definitions in **Formulas**. In the weapon editor, link an existing formula and change **Rate** on just this modifier. Setting 3 adds 30 instead of 20. **Reset** follows the shared rate again. **Customize copy** keeps stat links for parameters with matching names. If a link would be lost, you can cancel before changing the modifier. To change all linked uses, edit the shared definition under **Formulas**.
3. **Cancel** in the modifier editor drops the staged formula too. **Confirm** keeps the modifier and its local formula together in the owner draft. Save affected drafts and review the publication dependencies. Nothing is equipped or published by trying the example.
4. Choose **Fixed** or **Scaling** to return to a simpler method. With a formula, the chosen stat supplies `x` directly. Without a stat, enter a fixed **Input (x)**. The operation uses the result as its amount. For example, a percentage change of 20 adds 20%, while a multiplier of 1.2 multiplies the current value by 1.2. A template that returns the full adjusted value already includes its starting value.

### Customize a formula

Expand **Customize formula** to change the calculation visually or switch to **Expression editor**. Both use the same [numeric evaluator](../../game_data/formula_math.gd) and Godot math functions. The restricted operations support arithmetic, comparisons, powers, rounding, limits, interpolation, logarithms and `if(test, yes, no)`. Only the selected branch is evaluated. Arbitrary scripts and object access are unavailable.

- Each formula has one dynamic input and up to 12 named numbers. For example, enter `rate=2, bonus=5` under **Parameter names and limits**, refresh the fields and use `x * rate + bonus`. Optional ranges such as `x:0:100,rate:0:10` include both ends. **Purpose, units and search** lets you explain the formula and specify expected units. **Any** leaves the unit open.
- Under **Linked formulas**, select a shared definition and use `f1(x)` for the first link or `f2(x + 1)` for the second. The linked formula uses its own defaults. The [library](../../game_data/formula_library.gd) checks the expression, example, bounds and links. Unfinished calculations can stay in a draft. Invalid examples, unknown inputs, incompatible modifier units and circular dependencies block publication. If a live input falls outside the domain, that modifier is inactive.
- **Remaining percentage** applies a reduction to what remains. With 50% already removed, another 20% removes 10 percentage points, giving 60%. **Strongest first** instead increases the strongest contribution by a share of itself. With 40% and 20% these give 52% and 48% respectively. Step 12A supplies these calculations. Automatic grouping and reusable stacking profiles remain in [steps 12B and 12C](refinement_checklist.md#proposed-implementation-priorities).
- The editor and [stat graph](../../game_data/stat_graph.gd) use the same calculations. Tests compare Erik and Frostbite with an isolated published copy. The bound gameplay axe still lacks live wielder stats. The sample library and published content are unchanged.

## Definition IDs and project storage

Open **Game Data → References → Technical information** on a selected definition to see its permanent ID, readable internal name, dates and links. **Copy ID** copies the UUID. The weapon and armour editors also show the ID under **Identity**. [View the ID panel](../../docs/screenshots/game-lab-identity.png).

For example, rename Mithril to Moonsteel and open a breastplate that uses it. The material link stays intact. Duplicating the material gives the copy a new UUID. If imported entries have the same display name, the list includes their internal names. A definition describes a shared design. Individual world items, owners and durability belong to a future instance system.

### Share definitions with the team

1. Save a weapon or material in its editor. For direct edits in Game Data, choose **Save as draft** or **Save all**. Game Lab writes one text resource per definition under [game_data/definitions](../../game_data/definitions), for example `weapons/<uuid>.tres`. A rename keeps the same file. There is no shared index.
2. Review `git status --short` and add the changed and new resources, including any dependencies. Commit and push your branch. Saving in Game Lab does not run Git.
3. After the branch is merged, teammates pull the changes and open Game Lab or press **Reload**. The beta scans the category folders, checks filenames and IDs, then resolves links. If a previously open library changed on disk, save private work under **Backups** before reloading.
4. To share work for review, commit the working resources alone. To update the game, [publish individual definitions](#publish-one-definition) and include the corresponding published files in Git.

Two branches adding weapons write different files. If two designers independently create skills called Freezing Cleave, their weapons keep their respective skill UUIDs. The editor disambiguates colliding internal names. Edits to the same file can require manual Git conflict resolution. Review the merged content and reload to catch missing references, duplicate IDs and competing axe bindings. Commit related files together.

### Publish one definition

1. Choose **Save draft** to keep unfinished work or **Save as complete** to confirm the current values, including defaults. The older inspection tools can also open a detailed value review.
2. Select **Review values**. Check a property, a group or the entire definition. **Select defaults** selects suggested values for review, including intentional zeroes. **Confirm selected** records approval without creating overrides. Fix missing requirements in the draft. A confirmed definition can still have publication status **Draft**.
3. On the first review of the retained library, **Initial review** offers the existing 109 definitions together. Expand each entry to inspect the values. **Select all** includes all eligible pending values, including defaults. Confirm only the ones you want. Opening the library never approves anything. Later, **Review library** opens the same controls for the saved library.
4. Choose **Review publication…** to compare the saved entry with the published one. **Include required changes** adds the proposed prerequisites to the preview. Check every path and review any pending values. Published dependencies with private edits keep their published versions unless explicitly included.
5. Check affected entries, old and new values and unchanged references. **Publish selected** approves matching inherited and calculated changes and applies the selection together. If another editor changed files, reload and review again. Restart the game to use the published files.

For a custom selection use **Add to batch** on each definition. **Review batch** opens confirmation for those entries. **Publish batch** previews just the queued entries and proposed dependencies. Use **Remove** to take an entry out of the queue. Closing and reopening the panel clears the queue.

Approval records live in `game_data/definitions_reviews/reviews/<uuid>.tres`. Commit them alongside the relevant working definitions to share approvals. Published resources remain under `game_data/published/<category>/<uuid>.tres`. Include both affected weapon files if you change the bound axe.

Try changing the Raider's saved health from 245 to 420. The game keeps 245 until you publish the change. To abandon the edit, choose **Restore published** and confirm. This replaces the saved working entry and leaves the published version untouched. Cancelling leaves both copies intact. If a working entry was deleted, find its published copy in the review list to restore it with its original UUID. Restore any missing dependencies first. Save a private backup first if you want to keep both experiments.

### Unpublish a definition

Select a published entry, choose **Unpublish…** and review the [affected references](../../docs/screenshots/game-lab-unpublish.png). Choose a compatible published replacement for each affected definition or remove an optional reference. A required weapon needs a replacement. **Confirm unpublish** applies the approved changes together. Cancel leaves both libraries unchanged.

If Erik equips Frostbite in both copies, replacing it with Steel updates that link in both. His unpublished level stays private. If his draft already equips Iron, it keeps Iron. Draft-only users can still reference Frostbite. Frostbite keeps its UUID, changes and valid confirmations. Its dependencies remain published. Include all changed working, approval and published files when sharing this operation. An explicit empty marker prevents the old snapshot returning after the last removal.

### Migrate a previous publication

The clean baseline has no published entries. If an earlier checkout contains a populated version 7 [published.tres](../../game_data/published.tres), the game can read it while no individual published files exist. Choose **Migrate snapshot** in the publication panel to split those published values into UUID files. This is a separate operation before publishing any working changes. Commit the entire migrated set together. The original snapshot stays intact for recovery. Once individual files exist they take precedence, with no merging of missing values from the snapshot or drafts.

### Import existing work

**Backups** lists the three private slots and the previous full snapshot, if present. Choose a populated slot to [review differences](../../docs/screenshots/game-lab-import.png). Import adds missing definitions by default. Select the replacement checkbox only to take differing versions and the axe binding from the backup. Entries found only in the project stay in place. The import validates the combined references and saves to the project. It leaves the source files and gameplay snapshot unchanged.

The beta opens the shared project first. It reads version 7 snapshots and indexed backups under `user://game_lab_profile`, `user://game_lab_profile-2` and `user://game_lab_profile-3`. For pre-UUID drafts or raw JSON, use the earlier beta at `c175642` in a separate checkout to create a version 7 backup. The clean beta leaves those older files untouched. Importing a full earlier backup also restores any sample definitions it contains.

The [ID converter](../../game_data/definition_ids.gd) maps internal keys to UUIDs for inheritance, equipment, moves, skill pools and scores. The retained definitions keep their UUIDs. New definitions get random UUIDs once. Dates that were never recorded are shown as pre-existing or unchanged.

## What gets saved

| Control | Scope |
| --- | --- |
| Save draft | Writes this definition. Select new shared dependencies explicitly. |
| Save as complete | Checks requirements, saves and confirms the current values after review. Publication stays separate. |
| Unfinished → Save selected | Writes the selected drafts and keeps other work open. |
| Save all | Writes changed project resources, including changes made with Undo or Redo. |
| Project → Review external changes | Reviews disk changes and conflicts before reloading. Preserves unrelated edits and compatible history. |
| Backups | Imports old work or saves a private snapshot without publishing. |
| Undo, Redo, Discard | The workspace only offers compatible history for this owner. Discard confirms the affected definition. |
| Save changes in Actions or Tuning | Saves affected weapon, action, damage, cost, combat rule and NPC records to project files. |
| Playtest settings | Temporary test conditions such as slowed time or unlimited stamina stay in the arena. |
| Bind to axe | Chooses the one weapon profile to bind when publishing. Unbind to return the game axe to its original settings after publishing. |
| Save and confirm in older inspection tools | Saves the draft and opens the detailed value review. Cancelling leaves the draft saved. |
| Publish | Previews one or more saved entries, validates the combined selection and writes the approved changes together. |
| Unpublish | Resolves published references and removes the published copy while keeping the draft. |
| Restore published | Replaces the saved working copy after confirmation. The game files stay unchanged. |

The game reads published definitions only. Missing gameplay overrides use the game's original values. The game maps light, heavy and overhead slots to left, right and overhead Greataxe attacks. It reads base damage, damage scaling, six phase times, attack speed and handling. Missing slots retain game defaults. Raider and Imp combat stats, XP, chase speed and detection settings are also supported. Lab drafts never load in the game.

## Scope of the simulation

- A skill references one of the eight existing axe actions. The selected move takes priority when several skills share an animation. Select Flaming strike to audition it on the heavy swing. No extra key bindings, meshes or animation clips are generated. Editing phases from an individual weapon creates local overrides. Entering Actions from a shared skill or animation edits that shared motion.
- Combos measures the existing three-hit chain with draft timing. If a miss interrupts the chain at two metres, the view identifies the fallback to original timings. Chain Builder and follow-up lists remain design tools.
- Playtest applies health and stamina pools, stamina regeneration, axe balance, speed, movement and bonus damage. It handles health changes and periodic damage against single opponents, self stamina, timed movement, attack speed and damage changes, plus stagger against the dummy and knight. Encounter keeps its own group damage tools. Player effects, generated skills and the broader stat library are local to the lab.
- Inspect evaluates equipment, derived stats and conditional modifiers. Flat changes apply before summed percentages, multipliers, fixed values, floors and caps. The stat's own bounds apply last. Effects support chance, conditions, timing and stacking. A new definition needs a gameplay consumer before it changes the world.

## Reusing Godot and shared gameplay code

Use the [seven scope questions](../../AGENTS.md#scope-review-for-shared-mechanics) to check engine support, existing implementations and planned consumers. Start with the gameplay outcome and the designer's workflow. Compare Godot's built-in capabilities and existing project code with those needs, including performance and control. Reuse, extend or combine them where practical. Choose custom behaviour when it better serves the design and explain significant trade-offs. For example, Godot can detect a collision while a custom combat rule decides whether a glancing blow interrupts an attack.

Keep calculations that both Game Lab and gameplay need in a shared module. Game Lab supplies authoring controls, previews and explanations. Inspect and Playtest can use draft definitions. Gameplay reads published definitions. For the same inputs and rules, all supported paths should produce the same result.

For example, when adding a new way to scale Frostbite's damage, start with the [stat dependencies](../../game_data/stat_graph.gd) and [shared calculation](../../game_data/stat_calculation.gd). Use Godot's math operations where appropriate. Feed the preview and its explanation from that calculation, then test the same inputs against an isolated published copy. If the game lacks an input such as the wielder's Strength, identify that limitation in the preview and guide.

## Resource lifecycle

Apply the [project lifecycle principles](../../AGENTS.md#resource-lifecycle) when adding editors, previews and Playtest features.

1. **Keep definitions independent of live scenes.** Reading Erik’s equipment list should only require data. His current health, equipped models and active effects belong to a running session.
2. **Create only what the current view needs.** Build a stacking report when drawing its preview. Use Godot’s `@onready` for scene-dependent nodes that a derived scene would otherwise create twice.
3. **Give each object an owner.** Attach preview nodes to the scene that uses them. On redraw, cancel or exit, release old nodes and references. Removing a child alone leaves it alive.
4. **Repeat the workflow.** Use the [cleanup test](../../tests/game_lab_cleanup.gd) as an example. Open and cancel the Iron Great Axe five times, enter Playtest, return to Game Data and close Game Lab. Compare settled counts after each visit. Check that closing the lab restores the starting node count and leaves no new detached nodes. Also test exiting without opening optional views.
5. **Read the shutdown log.** Run `godot --headless --verbose --path . --fixed-fps 60 --script tests/game_lab_cleanup.gd` and check the affected workflow with rendering enabled. Unexpected warnings or errors fail verification even with zero assertion failures. Trace each report to its owner and rerun the affected paths.

Compare how Game Lab and gameplay create and control the same character during the [Phase 1 and 2 audit](refinement_checklist.md#phase-1-and-2-audit).

## Game Lab usability

Use the [shared terminology guide](terminology.md) for new and existing editors. Keep the same meaning in controls, previews, help and warnings.

- **Start with the common task.** Let designers complete it in the editor they are using. Offer sensible defaults, suggest compatible choices and reuse existing definitions where useful. Avoid making a designer create a shared resource for a one-off change.
- **Explain the outcome first.** Use plain language and a concrete gameplay example. Offer an explanation of how an automatic choice or calculation works, using the current inputs. Label invented example values clearly.
- **Keep advanced controls easy to find.** Collapse them by default. Show a short summary of active overrides, disabled entries and validation errors even when the controls are closed.
- **Keep changes predictable.** Follow existing editor conventions. Show what is inherited, what changed and which other definitions a shared edit affects. Offer manual choices, reset, undo and cancel where applicable. Keep previews isolated and distinguish draft saves from publication.

### Wording review

Follow the [terminology guide](terminology.md) and the [Step 12B.1 audit](wording_audit.md). Write for an RPG player who has never used Godot. Keep familiar RPG terms. Teach essential Game Lab concepts in context. Replace internal wording with the player's task. Keep calculation keys and saved IDs independent of display text.

**Choose a presentation that fits the decision.**

| Use | Example |
|---|---|
| A short label for a familiar property | Duration [5 seconds] |
| A question when choosing behaviour | Which checks must pass? |
| One relationship per editable sentence | Each additional slow applies at [25%] of its normal strength. |
| A descriptive checkbox for an on/off choice | Limit the combined slow |
| An optional generated summary for interacting choices | Describe which effects count, how they combine and where the limit applies. |

**Use four levels of information as needed.** The setting itself should let someone complete an ordinary task. A quick hint can explain an unfamiliar term. Optional detail explains the purpose, consequences and alternatives. A worked example can show the calculation and, where a preview exists, let the user change the inputs. Keep experimental values separate from the draft. Reuse shared explanations and the actual calculation code. Prefer the configured values, label invented examples, and explain when a setting helps before showing the mathematics. A familiar field such as Weight usually needs only a label and unit.

**Offer guidance where someone makes a choice.**

1. Start with a sensible default.
2. Identify existing definitions and features that could do the job.
3. Explain why the suggestion applies.
4. Explain when a separate definition would help.
5. Offer the relevant action directly when available.
6. Keep edits intact during inspection. Warn before leaving if edits would be lost.
7. Respect explicit choices. Show what a reset restores.
8. Keep information available on request. Make suggestions optional, warnings visible and blocking errors actionable. State what is blocked, such as publication.
9. Keep ordinary creation free of mandatory questionnaires.
10. Base suggestions on known matches and rules. Let the designer decide what they intend.
11. Explain what the designer controls and what it affects. Put specific configurations and invented numbers in optional examples.

**Before finishing an editor change**

- [ ] Walk the ordinary path without the guide. Check concise labels, shared terminology, units, defaults and what counts as one.
- [ ] Check that [each field's name explains its role](terminology.md#name-fields-by-their-role). Change the comparison method and check the labels, preview and error messages again.
- [ ] Check that [relationships are explicit](terminology.md#make-relationships-explicit). Read a suggested group name with the group collapsed. Can you tell who is affected and whether the source matters?
- [ ] Check the advanced path. Explain which values interact, who is affected, what is inherited and how to reset an override.
- [ ] Check what can be reused, what is local and what will change elsewhere. Distinguish applying, saving, confirming and publishing.
- [ ] Try an empty state and an invalid choice. Verify the message explains the consequence and a way to proceed.
- [ ] Verify examples against actual calculations. Confirm preview changes stay isolated and cancel leaves the expected draft.
- [ ] Render at the supported size. Check readability, clipping, wrapping, warnings and access to help. Keep stable control identifiers in behaviour tests when captions can change.

Reuse shared labels and explanations when their meanings agree. Keep the specific mechanic with its editor. Add focused automated checks for recurring errors and record gaps in the audit report. At phase boundaries compare related editors for consistent terms and outcomes. Repeat across the whole lab at the [final interface review](refinement_checklist.md#final-team-review).

### Check for conflicts

Apply the [guideline conflict check](../../AGENTS.md#guideline-conflict-check) when planning and verifying a Game Lab change. Pick a representative task and compare the ordinary path with the advanced one. A new capability should preserve the existing simple path. If an automatic choice can produce a surprising result, show its effect and how to change it.

For example, when extending Frostbite's damage scaling, verify that a designer can still add a flat bonus without learning a formula editor. Then check that they can find the advanced settings, explain Erik's calculated damage and cancel a preview without changing the saved axe. If hiding a setting would conceal an active override, keep the controls collapsed and show the override in the summary.

## Data foundation (RPG-147)

- [Schema](../../game_data/schema.gd) lists the supported kinds and compact field declarations. [Property definitions](../../game_data/property_definition.gd) expose their defaults, numeric bounds, units, choices and link targets by name. Use `book.properties(kind)` in editors and validation.
- [Navigation](navigation.gd) controls menu placement. [Editor layout](editor_layout.gd) groups fields and supplies help, with dedicated [weapon](weapon_layout.gd) and [armour](armour_layout.gd) pages. Moving a menu entry or changing a caption leaves the stored kind and field keys intact.
- [Record migrations](../../game_data/definition_migrations.gd) handle each definition before resolving its links. Existing files without `schema_version` are version 0. Version 8 introduced optional formula fields. Version 9 added optional selection links. Version 10 added optional stacking groups. Version 11 assigns Shaft bash to Thrust and carries over the old slot’s overrides and removals. When both slots were configured on one record, the explicit Thrust assignment takes precedence. Older definitions keep their links, list order and replacement behaviour. Unchanged files keep their original bytes, so teammates can work with mixed versions. A newer unsupported version stops loading and leaves the working library intact. Version 7 still applies to private backups and the previous full publication.
- For a future format change, add an ordered migration step and test an older record beside a current one. Preserve UUIDs, relationships and slot order. Use the same upgrade for project files, backup entries and published snapshots.

## Local and reusable entries (RPG-151)

An embedded effect, modifier, condition, trigger, formula or selection lives in its owner's file. It can have a name or show a summary of its settings. Each use has its own stable ID. A reusable definition has a separate permanent UUID and can be linked by many owners. Stats, skills, traits and tags keep shared identities.

The [entry model](../../game_data/local_entries.gd) supports local creation, linking, field edits, duplication, promotion and detaching where appropriate. New modifiers support local editing and duplication within the same owner. Reuse a trait, formula or selection to share a rule. Other resource types have further editor work planned. The existing Game Data editor checks shared edits on **Save as draft** and **Save all**. When another definition would change, review the affected uses before saving. Cancelling leaves the draft editable. Renames and fully overridden changes do not prompt.

- For [selections inside modifiers](#keep-a-change-on-one-modifier), promotion stays in the modifier's working copy until you apply it. Cancelling the modifier discards that change.
- The general entry model can also save a promoted definition independently through the editor's persistence callback. The draft keeps the same slot and now points to the shared definition. Cancel the owner and the new definition stays in the library. Nothing publishes automatically.
- Copying an item gives its embedded entries fresh IDs. Shared links keep their targets. Detaching takes the current settings, including local exceptions.
- Older **Compare**, **All** and **Any** conditions remain readable. The [condition editor](#conditions-and-tags-rpg-157) also supports nested equipment filters and linked rules. Circular references block saving. Empty new groups warn and stay unavailable.
- One shared effect rolls once per matching event, even with multiple grants. Independent local effects roll separately. Numerical modifiers can stack. The [Ignite test](../../tests/game_lab_reusable.gd) uses the existing periodic damage fields. Standalone statuses come later.

## Code and checks

[Schema](../../game_data/schema.gd) describes fields and bounds. [Project storage](../../game_data/project_library.gd) discovers UUID files and stages changes. [Private backups](../../game_data/definition_store.gd) retain the older indexed format. [Library](../../game_data/library.gd) resolves inheritance and validates references. [Character stats](../../game_data/character_stats.gd) keeps runtime timers and stacks per combatant. [Bridge](bridge.gd) connects the draft to the lab. [Game rules](../../game_data/game_rules.gd) use the [published library](../../game_data/published_library.gd) independently of the [review panel](publish_panel.gd) and [publication checks](publication.gd).

```sh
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
godot --headless --path . --fixed-fps 60 --script tests/game_lab.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_animations.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_weapons.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_weapon_navigation.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_armour.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_proficiency.gd
godot --headless --path . --fixed-fps 60 --script tests/smoke.gd
```

Tests write temporary profiles under `.godot/` and exercise publication against an isolated copy. On an unedited checkout of RPG-148, append `-- --verify-baseline` to the storage test to compare every project definition and axe move with the recovery library. Skip that optional comparison after adding or changing project content.
