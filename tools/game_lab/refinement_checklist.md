# Game Lab refinement checklist

## Armour protection and durability

These are proposed changes to the [armour editor](README.md#create-armour-armour-types-and-materials). All numbers below are starting values for playtesting.

- [ ] Give each armour type base protection and durability. Try Plate at 100 protection and 120 durability, and Chainmail at 60 and 80. Keep the existing slashing, piercing and blunt percentages on the type.
- [ ] Give materials separate protection and durability multipliers. Use 100% for both when no material is selected. Keep weight in kilograms on each piece.
- [ ] Test how much each slot contributes to total protection. Try Chest 100%, Legs 70%, Head 50%, Hands 20% and Feet 20%. Leave durability independent of coverage. Decide how to handle the remaining slots after comparing full sets.
- [ ] Show each step and its source in the property editor. Calculate protection as type base × material percentage × slot percentage. Apply the damage-specific percentage once to that result. Calculate durability as type base durability × material durability percentage.
- [ ] Let an individual piece override protection and durability separately. Check that changing the shared material updates only values that still inherit it. **Restore base** should recalculate the current inherited value.
- [ ] Compare the same construction in different materials, then compare a chest piece with gloves. Check that changing material keeps the piece's weight unchanged.

### Example values to test

| Material | Protection multiplier | Durability multiplier | Plate chest protection | Plate chest durability |
|---|---:|---:|---:|---:|
| Iron | 100% | 100% | 100 | 120 |
| Steel | 120% | 130% | 120 | 156 |
| Mithril | 150% | 160% | 150 | 192 |
| Adamantine | 180% | 220% | 180 | 264 |

With these values, a Mithril plate breastplate gives 150 protection and 192 durability. At 150% slashing protection it gives 225 points against slashing. Mithril plate gloves contribute 30 protection at 20% coverage. A Mithril chainmail chest piece gives 90 protection and 128 durability.

## Item valuation and merchant prices

Proposed for Game Lab. All prices and multipliers below are examples for playtesting.

- [ ] Give combat effectiveness and rarity independent controls. Try a rare ceremonial golden sword that sells for more than a common iron sword even though the iron sword performs better in combat. Changing rarity should leave combat stats alone.
- [ ] Calculate an item's gold value once, then use it to calculate what each merchant will pay or charge. Visiting a different shop should leave the item's underlying value unchanged.
- [ ] Price each benefit once. If Mithril's multiplier already covers its extra protection and durability, skip any extra charge for those inherited stats. Apply a separate rarity premium only for scarcity the material price does not already cover.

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
- [ ] Start with this order. Multiply the type's base value by material, slot, craftsmanship and rarity. Add the gold from extra benefits, then multiply the subtotal by the condition factor. Use ×1 for any unused multiplier and zero for missing bonuses. Round once at the end.
- [ ] Let designers adjust how strongly craftsmanship and rarity affect price, edit slot factors and choose whether extra benefits lose value with wear. Keep each material's own multiplier in **Materials → Economy**. Show a link to that setting from the calculation breakdown.
- [ ] Provide a condition slider for the preview. Start with linear depreciation, so 80% condition keeps 80% of the value. Let designers test a minimum resale value or a gentler loss for damaged gear. A damaged item at ×0.6 keeps 60% of its value.

### Worked example for a Mithril breastplate

| Step | Calculation | Running value |
|---|---|---:|
| Plate | Base value | 100 gold |
| Mithril | 100 × 3 | 300 gold |
| Chest | 300 × 1 | 300 gold |
| Masterwork | 300 × 1.5 | 450 gold |
| No extra rarity premium | 450 × 1 | 450 gold |
| Fire resistance enchantment | 450 + 50 | 500 gold |
| 80% condition | 500 × 0.8 | **400 gold** |

- [ ] Change Mithril from ×3 to ×2 in the preview. With all other settings unchanged, the breastplate should fall from 400 to 280 gold. Check that an iron piece and a relic with a fixed value stay unchanged.
- [ ] Restore Mithril to ×3 and let enchantments retain their value as the item wears. The preview should now show 450 × 0.8 + 50 = 410 gold. Compare this with the original 400 gold before saving.

### Merchant offers

- [ ] Add a merchant preview beside the item value. Show **You receive** when selling and **You pay** when buying. Adjust the merchant's buying and selling rates separately, then test bargaining skill, reputation, local supply and demand, merchant specialisation and whether the goods are stolen. Show each adjustment in gold.
- [ ] Try selling the same 400-gold breastplate to a blacksmith who pays 75% and an innkeeper who pays 50%. The player should receive 300 or 200 gold respectively. If the blacksmith charges 125% to sell it back, the player pays 500 gold.
- [ ] Check that the **Can be sold** and **Can be traded** settings work independently and that changing merchants never changes the item's stats, rarity or condition.

## Persistent storage and publishing

See the [beta storage guide](README.md#definition-ids-and-project-storage) for the current workflow. A designer should be able to save one definition, close the lab and come back to it without publishing unfinished work.

### Save, reopen and publish

- [x] Give the Game Data library a common way to load, save, find and delete definitions. Keep those operations independent of the file format or database so the editors can use the same controls if storage changes.
- [x] Store one text resource per definition in `game_data/definitions/<category>/<uuid>.tres`. Discover files on open or reload without a shared index.
- [x] Verify two branches can add weapons and same-name skills independently, merge through Git and retain the correct skill links without publishing.
- [x] Keep earlier local slots available through Backups. Show additions and differences before importing them into the project.
- [x] Make **Save** persist the current definition immediately. Require no second **Save draft** step. **Cancel** discards only unsaved edits. If a write fails, preserve the previous file and keep the editor open with the work recoverable.
- [x] Try creating Mithril from the breastplate form. Save the material, cancel the breastplate and restart Game Lab. Mithril should still be available. The unfinished breastplate should be absent.
- [ ] Keep editable drafts and published content separate. Under **Publish to game**, preview changes, check for missing links, duplicate IDs and inheritance loops, then export a consistent set of Godot resources. If validation fails, show the affected definitions and keep the previous published version playable.
- [ ] Keep versions for balance comparisons and rollback. Test a new Mithril protection multiplier in the lab, confirm the game still uses the previous value, publish, then restore the earlier version. Verify the game runs without the editor or a database connection.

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
| Durability | 85/100 | 32/100 |
| Enchantment | Fire | Frost |
| Owner | Robert | Paul |

- [ ] When implementing inventories, give each newly created axe its own instance ID and store its definition ID alongside it. Keep owner, current durability and individual enchantments on the instance. Damaging Robert's axe should leave Paul's axe and the shared design unchanged.
- [ ] Trade Robert's axe to Paul, drop it, pick it up, save, reload and reconnect both players. Verify that both clients agree on the same two instance IDs and their individual state. Trading transfers ownership while preserving identity. Creating a third axe gives it a new instance ID.

## Attack speed and handling

- [ ] Let the chosen animation and its phase timings in **Actions** set the natural pace of each attack at ×1.0 (100%). Remove the standard weapon attack speed field. For a faster axe, choose a quicker swing or adjust that action's timings. A magical axe can grant a haste effect while equipped.
- [ ] Give characters an attack speed multiplier starting at ×1.0. Let skills, traits and effects change it. Under **Game Data → Calculations**, try limits of ×0.5 to ×1.25 in Playtest. Treat a complete freeze as its own status. Keep attack, defence, movement and overall action speed distinct from the global Playtest speed control.
- [ ] Keep damage, stamina spending, cancellation, parry and combo events aligned with their positions in the affected animation. Apply and remove a slow partway through a swing. Check that events happen once and the opponent's own timing stays independent.
- [ ] Test a 1.80 s Great Axe Heavy Attack at constant speed. Divide the original duration by the multiplier. Chilled (×0.8) takes 2.25 s, normal (×1.0) takes 1.80 s and Berserk (×1.2) takes 1.50 s. Try a frost spell that slows attacks by 15% and movement by 40% independently.
- [ ] Remove **Handling** from weapon types, individual weapons, Playtest and timing calculations. Check existing overrides and flag any non-standard speed or handling values for review before retiring them. Verify that preparation and windup use the same playback rate as the remaining phases in the lab and published game.
- [ ] Give each action separate movement and turning limits per phase. Try allowing 80% movement and 100% turning during preparation, then 10% movement and 5% turning during the strike. Check whether a sidestepping opponent can escape once the axe gains momentum. Avoid adding another automatic timing penalty for weapon weight.
- [ ] Test a proficiency passive such as **Controlled Momentum** that improves turning during windup by 15%, reduces stamina cost by 10% and opens an extra cancellation opportunity. Show which settings the passive changes.

## Weapon length and attack reach

- [ ] Under **Model & Collision**, edit the model, scale, grip points and damaging areas. Show the model's total length and primary grip-to-tip distance as calculated measurements. Keep the axe head and shaft distinguishable when checking contact.
- [ ] In **Actions**, trace the damaging areas during active frames. Measure minimum and maximum reach from the character's starting position and show the sweep from above. Include grip, pose, body rotation and forward movement. Compare a slash and a lunge with the same sword. Use these measurements to help AI choose an attack at a given distance.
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
- [ ] In **Actions → Impact Analysis**, graph speed over the animation with phase boundaries and active windows. Scrub or step through contact. Show current and peak speed, hit location, direction, mass, impact and predicted reaction against the selected target.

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
- [ ] In **Actions → Interruptions**, show the target's resistance by phase, including character, armour, stance, traits, effects and structural damage. In the baseline test the hit must exceed resistance. Try just below, equal to and just above the threshold.
- [ ] Strike a knight performing a Great Axe Heavy Attack with interrupt strength 40. Try resistance 10 in preparation, 30 in windup, 80 in acceleration and strike, 50 in follow-through and 15 in recovery. The hit stops preparation, windup and recovery. The knight can take damage while completing the swing.
- [ ] In **Game Data → Calculations**, test resistance 80, 72, 64, 56 and 48 at 0%, 25%, 50%, 75% and 100% structural damage. A warhammer user builds 75% structural damage so an ally's sword strike of strength 60 can stop a swing that previously resisted it. Have an enemy priest restore balance and repeat. Test any chance of interruption at extreme damage separately with repeatable random seeds.
- [ ] Test the full range of reactions for each skill. If the action continues, allow no reaction or a flinch. If it stops, use stagger resistance and the skill's limits to select light stagger or a stronger reaction. Try Light Attack from flinch to medium stagger, Heavy Attack from flinch to heavy stagger, Pommel Strike fixed at light stagger, Shield Bash from light stagger to knockdown and Earthquake from medium stagger to knockdown. Respect immunities and explain the final result.
- [ ] In **Playtest**, choose both characters and actions, adjust impact and resistance temporarily, move contact across a phase boundary and step through the result. Log the impact, traits, current resistance, interruption decision, reaction and time until control returns.
- [ ] Have three goblins attack repeatedly. Compare +50% interrupt resistance for one second after a light stagger with shortening repeated staggers. Test each protection separately. Check whether the player gets a chance to defend and whether a heavy hit can still break through.

### Shared reaction animations

- [ ] In **Actions → Hit reactions**, start with one shared clip for each reaction below. Begin with a default humanoid set. Let heavily armoured, agile and undead humanoids override individual clips. Allow separate orc and demon sets. Later compare front, back, left and right reactions using the incoming direction.

| Reaction | Example time before full control | Motion |
|---|---:|---|
| Flinch | No lost control | Upper-body twitch while the current action continues |
| Light stagger | 150 ms | Brief recoil, then regain the ready stance |
| Medium stagger | 400 ms | Recoil and take one corrective step |
| Heavy stagger | 800 ms | Stumble several steps and regain balance |
| Knockdown | 1,500 ms or longer including getting up | Fall to the ground |
| Get up | Part of the knockdown trial | Rise into the appropriate stance |

- [ ] Give stagger reactions three editable phases. **Impact** shows the initial recoil. **Imbalance** shows the struggle to stay upright. **Recovery** returns the character to a usable stance. Show phase boundaries, movement limits, cancellation windows and when each control returns on the Actions timeline. Count the reaction's recovery once.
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

- [ ] Use the shared impact calculation for weapon hits. Derive displacement from the hit and the target's resistance. Keep the existing fixed weapon distance available for comparison while testing the new calculation. Show the resulting distance on the weapon and action previews.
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

- [ ] In **Game Data → Calculations**, compare the existing fixed distances with impact-based movement. Show the source of each adjustment, including resistance and any cap. Keep skill direction and exceptions in the skill editor. Preview reaction steps alongside the trajectory in **Actions**.
- [ ] In **Playtest**, choose attacker, target, attack or chain and starting separation. Temporarily adjust impact, push strength, resistance, gear, bracing, facing and approach speed. Use the shared environment controls to select the surface, slope and obstacles. Provide individual resets and **Reset all**.
- [ ] Compare the same ordinary attack chain with pushback disabled and with subtle pushback. Start inside comfortable reach, then repeat at the edge of reach. Keep the target stationary except for hit reactions and use identical inputs. Log distance after each hit, remaining reach and whether the next strike connects without an extra step. Repeat with a shield shove to verify that deliberate separation still works.
- [ ] Draw the contact point, push direction, predicted path and actual start and end positions. Step through the replay. Log impact, resistance, predicted and actual distance, remaining speed at obstacles, guard state, stagger and time until control returns. Save paired presets without changing the source definitions.
- [ ] Repeat a shove into a second character on two computers. Check that both players see the same final positions, reactions and damage, with one application per contact.
