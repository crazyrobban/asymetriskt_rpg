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
