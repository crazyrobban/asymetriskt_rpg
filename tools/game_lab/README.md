# Game Lab beta · RPG-135, RPG-137 and RPG-138

Open [game_lab.tscn](game_lab.tscn) in Godot 4.8 and press **F6**, or run this command from the repository root.

```sh
godot --path . tools/game_lab/game_lab.tscn
```

[Game Data](../../docs/screenshots/game-lab-weapons.png) · [Field guide](../../docs/screenshots/game-lab-focus.png) · [Weapon picker](../../docs/screenshots/game-lab-picker.png) · [Actions](../../docs/screenshots/game-lab-actions.png) · [Characters](../../docs/screenshots/game-lab-characters.png) · [Inspect](../../docs/screenshots/game-lab-inspect.png)

Game Lab opens on **Game Data**. Use **Characters** to choose a fighter, **Actions** to tune a move, **Combos** to compare poses and **Playtest** to try the draft.

The [original beta](../combat_lab_beta/README.md) remains available. Each lab has separate local settings.

## Browse and assign great axe animations

Open **Game Data → Animations** or start the scene with `godot --path . tools/game_lab/game_lab.tscn -- --animations`. Search for a motion or filter by category. The [library](../../docs/screenshots/game-lab-library.png) groups 16 existing controller variations into light attacks, heavy attacks, secondary attacks and defence. Select a record to see its ID, underlying controller, timing and linked skills and weapons. Renaming a record keeps its ID. **Preview in Actions** shows the shared motion. The animation button in Actions returns to that record.

1. Choose **Weapons → Iron great axe → Moveset → Heavy attack**. Under **Animation**, pick **Heavy diagonal**. Under [Animation variation](../../docs/screenshots/game-lab-variation.png), pick **Explosive diagonal**. Each playback uses this fixed choice.
2. Select **Heavy overhead** instead. It has a single version, so the variation list disappears. Damage, cost, effects and explicit phase changes stay with the skill. Check the grip, weapon path, hit window and next attack after changing a motion.
3. **Restore base** beside the animation removes just this choice. In **Skills**, a change updates every inheriting user of the skill. **Weapon types** sets a family default, and **Weapons** sets a local exception. **Save draft** keeps the result for later sessions.

The first time a version 1 draft loads, the beta adds the extra built-in variations in memory. Saving writes a version 2 draft. Use a separate draft slot if you also want to edit the original with an older beta.

### Register a variation or plan a new clip

- For different timing on an existing motion, select **Duplicate**, give it a name and edit the phase values. Alternatively, select **+ New**, choose a family and an existing style and click **Register variation**. An unassigned record cannot be previewed or equipped. The new variation appears in the corresponding skill and moveset lists.
- For a new motion, open the [creation guide](../../docs/screenshots/game-lab-guide.png) with **Create animation**. Edit the suggested request and use **Copy animation request** to take it to Codex. The guide uses the selected motion ID and the current test weapon.
- In Blender, use `player/human.glb` as the skeleton reference. Author a separate Action. Check the contact pose, both hands and the feet. For a heavy diagonal, compare the last pose with the start of the underhand swing. Export the selected Action with its skeleton to a new GLB under `animations/humanoid/great_axe/<category>/`. Verify the imported tracks on the player skeleton in Godot.
- A new GLB needs code to bind its tracks to the rig. Add its controller mapping in [motions.gd](../../game_data/motions.gd), its stable definition and timing in [defaults.gd](../../game_data/defaults.gd), and connect playback in [bridge.gd](bridge.gd) and the corresponding rig controller. Check Actions, Combos and Playtest. This beta uses existing controllers only. Publishing still uses the game's original three attack directions and supported stats and timings.

## Try changing one axe and a whole family

1. Open **Game Data → Weapons → Executioner’s great axe → Moveset**. Select **Heavy attack**. The weapon deals 180% of its 120 base damage, spends 30 stamina and has a 20% chance to cause bleeding. The axe trades Shaft bash for Execution.
2. Select **Edit base** to reach **Heavy great axes**. Change Preparation to 250 ms, then use **Back**. The axe inherits the new time and keeps its damage, stamina and bleed rules. Iron and steel axes belong to another branch.
3. Type **140** in Damage to make this weapon’s Heavy attack deal 140% of its base damage. **Restore base** removes the local value and follows future changes again. Hover over the field to see which other weapons follow it. An older draft can show **Saved rule**. Its calculated value is shown and the rule stays intact until you change that field. Modifiers and effects still offer arithmetic operations.
4. **Replace** assigns another skill to a slot. **Remove** hides it on this branch. **Restore slot** drops that local change. **Detach** copies the effective skill and freezes the six phase lengths. Linked animations, modifiers and effects can still be shared. **References** shows incoming and outgoing links. A definition in use must be unlinked before deletion.
5. Use **Preview** to check the animation and stamina timeline. In **Playtest** turn off unlimited stamina and dummy health to see the costs and damage. Use **Tuning** for the detailed combat and NPC editors. See the [beta controls](../combat_lab_beta/README.md) for movement and camera controls.

Open **Extend** or **Full screen** and hover over a property for its meaning, source and base value. The test weapon appears in the footer. Select a weapon that belongs to a type to test its inherited values.

## Choose what Actions edits

- From **Actions**, select **Weapons → Great axes → Iron great axe**. Click a move or choose **Edit weapon**. You can also choose a weapon and move under **Game Data → Moveset** and click **Open in Actions**.
- To edit a family, choose **Change**, select **Great axes**, leave the weapon blank and click **Edit shared type**. Check the names in the preview first. The type supplies defaults to its descendants. A local value takes priority for that field.
- Expand a group or search by name, group or status. **Inherited** follows a parent, **Changed** has local edits and **Local** is an added or replaced skill. Heavy attack and Execution on the Executioner’s great axe can use the same clip and have different timings. Removed actions stay in the Game Data moveset for restoration.
- **Save changes** applies the edit to the open draft. **Cancel** returns to the last applied values. **Save draft** in Actions applies pending changes and writes the entire selected draft locally. Use **Game Data → Moveset → Restore slot** to drop all local changes to a slot, including timing and cancellation. Restoring a locally added slot removes it.
- Phases, hit and combo windows and cancellation settings follow the selected action. Opening a shared skill or animation directly edits its shared motion. The global input buffer remains under **Game Data → Combat rules**. Preview speed and grip stay in local lab settings. The standalone Combat Lab beta keeps its own preset controls.

## Build a character

- In **Characters**, select Gruk and choose **Inspect**. Orc and Strong each grant five Strength. Carry capacity becomes 20 + 3 × 20 = 80. Switch to 20% health to inspect the conditional Berserker speed bonus.
- Equip the Ring of Endurance to get 10 stamina on a successful parry. Unequip it to remove that benefit. An effect linked through several sources is triggered once per event. Distinct modifiers from separate equipped sources can stack.
- Choose a consumable and press **U** during Playtest. Try a health potion after taking damage or use the potion of haste for a four-second speed boost. The lab permits repeated use without managing an inventory.
- **Generate fighter** copies the selected template, chooses a seed and personality, and draws techniques without replacement from its proficiency pool. AI weight controls the draw. In Sparring the template supplies the player's axe and pools. Its behaviour settings tune the opposing knight. An explicit behaviour profile takes priority over the blend of weapon, class, subclass and race. Personality adjusts pressure, reaction, accuracy and parry.
- **Game NPCs** opens the separate catalog of game actors. Combat templates share the Warrior preview rig. They do not spawn new actors in the world.

## What gets saved

| Control | Scope |
| --- | --- |
| Save draft | Writes the chosen library slot under `user://`. Draft 1 loads on startup if present. Select another slot and press **Load** to switch. |
| Undo, Redo, Discard | Undo and redo retain up to 40 edits. Discard restores the last loaded or saved library. |
| Save changes in Actions or Tuning | Applies supported weapon, action, damage, cost, combat rule and NPC edits to the open draft. Save the draft to keep them with the profile. |
| Playtest settings | Temporary test conditions such as slowed time or unlimited stamina stay in the arena. |
| Use as game axe | Chooses the one weapon profile to bind when publishing. Unbind to return the game axe to its original settings after publishing. |
| Publish to game | Asks for confirmation, validates the library and writes [published.tres](../../game_data/published.tres) for the next game launch. This is a project file. Review its diff before sharing it. |

The shipped resource is empty. The game keeps its original values until publication. The game maps light, heavy and overhead slots to left, right and overhead Greataxe attacks. It reads base damage, damage scaling, six phase times, attack speed and handling. Missing slots retain game defaults. Raider and Imp combat stats, XP, chase speed and detection settings are also supported. Lab drafts never load in the game.

## Scope of the simulation

- A skill references one of the eight existing axe actions. The selected move takes priority when several skills share an animation. Select Flaming strike to audition it on the heavy swing. No extra key bindings, meshes or animation clips are generated. Editing phases from an individual weapon creates local overrides. Entering Actions from a shared skill or animation edits that shared motion.
- Combos measures the existing three-hit chain with draft timing. If a miss interrupts the chain at two metres, the view identifies the fallback to original timings. Chain Builder and follow-up lists remain design tools.
- Playtest applies health and stamina pools, stamina regeneration, axe balance, speed, movement and bonus damage. It handles health changes and periodic damage against single opponents, self stamina, timed movement, attack speed and damage changes, plus stagger against the dummy and knight. Encounter keeps its own group damage tools. Player effects, generated skills and the broader stat library are local to the lab.
- Inspect evaluates equipment, derived stats and conditional modifiers. Flat changes apply before summed percentages, multipliers, fixed values, floors and caps. The stat's own bounds apply last. Effects support chance, conditions, timing and stacking. Stats such as crafting, reputation, mana costs and cooldowns are definitions for future systems. A new definition needs a gameplay consumer before it changes the world.

## Code and checks

[Schema](../../game_data/schema.gd) describes fields and bounds. [Starter records](../../game_data/defaults.gd) use the same structure as new content. [Library](../../game_data/library.gd) resolves inheritance and validates references. [Character stats](../../game_data/character_stats.gd) keeps runtime timers and stacks per combatant. [Bridge](bridge.gd) connects the draft to the lab. [Game rules](../../game_data/game_rules.gd) reads the published resource independently of the editor.

```sh
godot --headless --path . --fixed-fps 60 --script tests/game_data.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab.gd
godot --headless --path . --fixed-fps 60 --script tests/game_lab_animations.gd
godot --headless --path . --fixed-fps 60 --script tests/smoke.gd
```

Tests write temporary profiles under `.godot/` and exercise publication against an isolated copy.
