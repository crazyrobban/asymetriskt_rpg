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
