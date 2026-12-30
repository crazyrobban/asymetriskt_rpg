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
