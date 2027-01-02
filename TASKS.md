# Medieval Co-op RPG Tasks

We're building a 3D medieval RPG in Godot with an over-the-shoulder camera. Our proposed first milestone is a short quest that Robert and Paul can play together from separate computers.

## How to claim work

1. Check `TASKS.md` on [crazyrobban/asymetriskt_rpg](https://github.com/crazyrobban/asymetriskt_rpg). Pick an `Unclaimed` row and check its dependencies.
2. Replace `Unclaimed` with `Robert` or `Paul`, set the status to `In progress`, and get the claim onto `main` so the other person sees it.
3. If you're blocked, set the status to `Blocked` and add a note below with the task ID and what you need. To release a task, reset it to `Unclaimed` and `Open`.
4. Reference the ID in your pull request. Once the completion check passes, set the status to `![Done]` in the same pull request to display the green badge. Keep your name on the task.

## 1. Set up the project

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-01 | Verify GitHub access for Robert and Paul | Robert | ![Done] | — | Both creators can clone the project and push a branch. |
| RPG-02 | Agree on a Godot version and target platforms | Robert | ![Done] | — | The README lists the agreed Godot version, platforms, and setup steps. |
| RPG-03 | Create the starter 3D project in Godot | Robert and Paul | ![Done] | 01, 02 | Both creators can open `project.godot` from a fresh clone and run the main 3D scene with F5. The `.godot/` cache stays ignored. |
| RPG-04 | Choose how players connect | Unclaimed | ![Done] | 02 | Document how players start and join a session and which machine controls shared game state. |
| RPG-13 | Add a Godot build script for Windows and Linux | Unclaimed | Open | 03 | One documented command creates the Git-ignored `build/` folder and rebuilds both executables from the current local source. Verify the Windows `.exe` and Linux executable each launch on their target OS. |

## 2. Explore together

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-222 | Choose Combat Practice or North Road in co-op | Robert | ![Done] | 08 | The host selects either destination. Every player starts together, can move independently and sees the same encounter or road seed. |
| RPG-05 | Block out a medieval courtyard | Unclaimed | Open | 03 | The scene has two spawn points, a gate, stairs, and solid walls. |
| RPG-06 | Add third-person movement | Unclaimed | ![Done] | 03 | A player can walk, sprint, turn, and stop against obstacles. |
| RPG-07 | Build the over-the-shoulder camera | Unclaimed | ![Done] | 05, 06 | The camera follows behind the character, rotates freely, and stays clear of walls at the gate. |
| RPG-08 | Implement session creation and joining | Robert | ![Done] | 04, 05 | Parties of two to four players join the same courtyard and spawn separate characters. A fifth player cannot join. |
| RPG-09 | Synchronize players | Unclaimed | Open | 07, 08 | Each player sees all other players move and turn. Each controls only their own character and camera. |
| RPG-22 | Host migration | Robert | ![Done] | 08, 09 | Test both a host quitting and a host crash. In each case, pause play and show “Host migration in progress” while a remaining player takes over as host. Dismiss the message and resume from the last synchronized game state without crashes or desynchronization. |

## 3. Complete a shared quest

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-10 | Add a gatekeeper and a missing key | Unclaimed | Open | 05, 09 | Either player can accept the quest. Both see the same objective. |
| RPG-11 | Synchronize key pickup and gate unlocking | Unclaimed | Open | 10 | Either player can collect the key. Simultaneous attempts award one key, and the gate opens for both. |
| RPG-12 | Playtest on two computers | Unclaimed | Open | 11 | Complete the quest twice with a different player collecting the key each time. Log any bugs with reproduction steps. |

## 4. Gameplay mechanics

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-14 | Inventory system | Robert | ![Done] | 03 | The player can pick up items, view them in the inventory, and drop them without losing or duplicating items. |
| RPG-15 | Movement | Robert | ![Done] | 06 | Check smooth transitions between idle, walking, sneaking and sprinting. Feet should match travel speed through turns and stops. Verify the revised body proportions, posture and clothing in motion and in co-op. |
| RPG-105 | Toggle walking pace | Robert | ![Done] | 06, 15 | Press V to switch between a slow upright walk and the normal pace while holding W. Check that sprint and sneak temporarily override walking, menus ignore the toggle and each player controls their own pace in co-op. |
| RPG-16 | Armor wearing (Appearance and stats) | Robert | ![Done] | 14 | Equipping armor changes the character’s appearance and stats. Removing it restores both to their previous values. |
| RPG-101 | Placeholder armor tiers | Robert | ![Done] | 14, 15 | Equip robes and leather as light armor, iron chain mail and iron scale mail as medium armor, and Oriental (samurai), iron plate and steel plate as heavy armor. Give every set except robes a matching helmet, gloves or gauntlets, pants and boots. Use simple shapes and flat colors. Allow mixed sets, show each rating and apply their total to incoming hits. Robes cover the legs and lock all pants. Check swaps, saves, drops and co-op appearance. |
| RPG-17 | NPCs | Unclaimed | Open | 03 | The player can approach an NPC, start a conversation, and return to normal movement when it ends. |
| RPG-103 | Co-op dialogue system | Unclaimed | Open | 10, 17 | The player who starts the conversation controls skipping and makes each dialogue choice. Other participants can vote for their preferred reply. Verify that the initiator can override the vote and all participants see the same outcome. If the initiator accepts a quest, all participants receive it. Players outside dialogue range cannot join, vote or receive the quest. |
| RPG-18 | Enemies | Paul | ![Done] | 03 | An enemy detects the player, gives chase, attacks within range, and stops pursuing when the player escapes. |
| RPG-19 | Lockpicking | Unclaimed | Open | 03 | The player can pick a locked door or chest. Success unlocks it, while failure leaves it locked. |
| RPG-20 | Pickpocketing | Unclaimed | Open | 14, 17 | A successful attempt transfers the selected item from an NPC to the player exactly once. A failed attempt leaves both inventories unchanged. |
| RPG-21 | Disarming traps | Unclaimed | Open | 03 | The player can disarm an active trap. Once disarmed, it no longer triggers when either player crosses it. |
| RPG-23 | Public server list | Unclaimed | Open | 08 | The in-game browser lists public game servers using a directory hosted on Robert’s cloud server. Each entry shows the server name, the current number of players online, and whether a password is required. Verify that the count updates as players join and leave. |
| RPG-24 | Player creation and four player slots | Robert | ![Done] | 03 | The player can create one character in each of four slots by naming the slot and choosing Warrior, Rogue, or Mage. After creation, the slot name and base class are permanent. Verify that both remain unchanged and cannot be edited after restarting the game. |
| RPG-25 | Attacking | Robert | ![Done] | 18 | The player can strike an enemy in melee range. A hit deals damage once per strike, and a miss deals none. |
| RPG-26 | Blocking | Paul | ![Done] | 18 | Blocking reduces or prevents damage from an incoming attack. Releasing the block restores normal damage from the same attack. |
| RPG-27 | Jumping (Rogue only) | Robert | ![Done] | 06, 24 | A Rogue can jump from the ground, land, and jump again. Verify that the same input cannot make a Warrior or Mage jump. |
| RPG-166 | Build Game Lab stacking groups | Paul | In progress | 163 | Configure, compare and publish stacking rules. Verify shared calculations, target limits, automatic matching and isolated Frostbite and Ice Nova previews. |
| RPG-164 | Rogue climbing and wall jumps | Robert | ![Done] | 15, 27, 28 | Hang from a ledge, pull up, walk across tall rooftops and drop down with matching animations and sounds. Jump at a wall, then press away and jump during a short contact window to reach a higher ledge. Verify a normal jump falls short and only Rogues can climb. |
| RPG-28 | Sneaking | Robert | ![Done] | 06, 18 | The player can enter and leave sneak mode. On the same approach, the player can get closer to an enemy before detection while sneaking than while walking. |
| RPG-29 | Ranged weapons (bows and crossbows) | Unclaimed | Open | 18 | The player can aim and fire both a bow and a crossbow. Verify that arrows and bolts damage enemies they hit and stop at solid obstacles. |
| RPG-34 | Leveling and XP | Robert | ![Done] | 24 | Characters earn XP and level up when they reach each XP threshold. The HUD shows the character’s level and progress toward the next level. Verify that each character retains its own level and XP after switching slots and restarting the game. |
| RPG-139 | Choose a subclass at level 10 | Robert | ![Done] | 34, 110 | Offer the subclasses for each base class from level 10 onward. Keep the third Warrior option locked. Require confirmation and verify that each character keeps its choice across restarts without changing base abilities. |
| RPG-35 | Perk tree | Unclaimed | Open | 34 | The perk tree shows which perks the character can unlock based on level and XP. Choosing a subclass adds its perks to the tree while keeping all base class perks available to unlock. |
| RPG-36 | Add placeholder Rogue and Mage models | Robert | ![Done] | 24 | Warrior, Rogue and Mage are easy to tell apart from behind. Verify the selected model at rest and in motion, both locally and on other players’ screens. |
| RPG-38 | Stamina | Robert | ![Done] | 03 | Each player has a separate stamina pool. Spending stamina reduces it without going below zero. When the player stops spending stamina, it regenerates up to its maximum. |
| RPG-39 | Dodging | Robert | ![Done] | 06, 38 | The player can dodge in a chosen direction to evade an incoming attack. Each dodge costs stamina exactly once. With insufficient stamina, the player cannot dodge and loses no stamina. |
| RPG-40 | Shared player model and character customization | Robert | ![Done] | 24, 36 | All three classes use one rig and class-colored underwear. Customize body, face and hair, then verify appearance after restarting and in co-op. |
| RPG-86 | Weapon animation and character detail pass | Robert | ![Done] | 40, 44–53, 83 | Compare distinct ready poses and four directional attacks for each weapon set. Check facial controls, skin tones, saved looks and co-op portraits. |
| RPG-41 | Unarmed blocking animation | Robert | ![Done] | 26, 40 | Holding block raises both arms into a guard on all three classes. Releasing it restores normal motion in solo and co-op. |
| RPG-75 | Dagger Trauma and combat damage balance | Paul | ![Done] | 71, 70 | Trauma Attack (default E) on an exposed head grants five seconds of shared 65% direct damage accumulation. Pink Trauma persists and kills below its threshold, including on Bleed ticks. |
| RPG-71 | Mace and exposed head combo | Paul | ![Done] | 69, 14 | A prone mace overhead knocks off the raider's helmet once. Daggers can hurt the exposed head while body armor still protects the torso. Test solo and co-op. |
| RPG-70 | Bleeding stab against prone enemies | Paul | ![Done] | 69 | Land a stab on a prone enemy. Show bleeding particles and deal 5 HP each second for six seconds in solo and co-op. |
| RPG-69 | Sword sweep and prone reaction | Paul | ![Done] | 66 | Sweep (default Q) knocks down an enemy and shows a two-second Prone timer. A solo or teammate overhead started in time can score one critical hit, including after expiry. Verify misses and recovery. |
| RPG-66 | Directional attacks with movement locked | Paul | ![Done] | 25 | On left-click, use the held key to select the attack. **A** swings right to left, **D** swings left to right, **W** strikes overhead and **S** stabs forward. Stop movement immediately, even when sprinting. Keep the player in place through windup, strike and recovery. Changing keys must neither move the player nor change the attack. When the animation ends, resume movement only if a movement key is still held. Verify in solo and co-op. |
| RPG-79 | Draw, sheathe and idle with weapons | Robert | ![Done] | 14, 40, 44 | Sheathe a sword, mace or dagger to resume the normal pose without unequipping it. Draw each weapon into a distinct ready stance with subtle idle breathing. Verify that the stance and breathing return after attacks and blocks in solo and co-op. |
| RPG-81 | Combat target lock | Paul | ![Done] | 39, 77, 79 | Tab selects or cycles enemies, middle click releases. Orbit, camera, attacks and dodges follow the selected enemy independently per player. Show a marker and release on death or distance. |
| RPG-82 | Release defeated targets safely | Paul | ![Done] | 81 | A lethal hit in a group releases the lock and updates the HUD without accessing a freed enemy, including between physics ticks. |
| RPG-83 | Combat stances and weapon grips | Robert | ![Done] | 49, 50, 51, 52, 79 | Check staggered feet, a right-swept greatsword carried point down on the back, Rogue reverse grips, crossed dagger blocks and two hands on a solo staff. |
| RPG-85 | Cloak clearance for heavy weapons | Robert | ![Done] | 43, 83 | Verify that a stowed greatsword and greataxe stay outside the cloak at rest, while moving and across body sizes. |
| RPG-88 | Set initial stats for all placeholder weapons and armor | Unclaimed | ![Done] | 14 | Verify that every item has a durability value, every shield and piece of clothing has an armor rating, and every weapon has separate piercing, slashing and blunt damage values. These stats are placeholders for playtesting. |
| RPG-102 | Wooden round shield and metal heater shield | Robert | ![Done] | 14, 26, 60 | Equip either shield with a sword, axe or mace. Verify high shield armor applies only while actively blocking with the shield raised. Each blocked hit wears down that shield. At zero durability it gives no protection. Check inventory stats, swaps, drops, saves and co-op appearance. |
| RPG-104 | Split placeholder weapon damage and standardize durability | Robert | ![Done] | 88, 101, 102 | Show piercing, slashing and blunt damage for every weapon, including both daggers. Verify the values add up to the damage dealt by a normal hit. Every item starts at 100 durability. Check shield wear and saved inventories. |
| RPG-170 | Weapon condition and wear | Robert | In progress | 16, 104 | Compare Pristine, Normal and Damaged weapons by name and appearance. Check hits, repairs, both daggers, saved gear, dropped items and co-op. |
| RPG-114 | Demon Imp movement, defense and appearance | Robert | ![Done] | 18, 25, 55 | Give the imp a faster pursuit, a backward dodge against incoming attacks and a visible guard against smaller weapons. Greatswords and greataxes must break through. Keep its size, improve the silhouette and face, and check rendering cost in packs. |
| RPG-136 | Crossbow imp, shaman and armored axeman | Robert | ![Done] | 55, 114 | Fight a ranged imp, a larger healing shaman and a larger two-handed axeman with sparse randomized armor. Verify a raised imp recovers its own fallen weapon and returns to combat at half health. |
| RPG-163 | Build shared Game Lab selection rules | Paul | In progress | 162 | Create, link, override and promote selections. Verify matching, priority, limits, explanations, modifier compatibility, reload and isolated publication. |
| RPG-162 | Build the Game Lab formula engine | Paul | In progress | 158 | Author reusable and local formulas, compare graphs and explanations, and verify Erik and Frostbite scaling through isolated publication. |
| RPG-158 | Unify Game Lab stat calculations | Paul | In progress | 157 | Verify additive bonuses, overrides, scaling, precision, source inspection and isolated comparisons with Erik and Frostbite. |
| RPG-157 | Extend Game Lab conditions and tags | Paul | In progress | 156 | Verify Frostbite and Erik checks, reusable rules, tag sources, previews, validation, reload and publication. |
| RPG-156 | Target Game Lab modifiers and track shared prerequisites | Paul | In progress | 154 | Isolate Frostbite’s Heavy Attack bonus, explain matches, preserve inherited edits and verify shared flags, reload and publication. |
| RPG-155 | Hand-placed winged imp boss | Robert | ![Done] | 55, 114 | Face a towering imp with burning wings, a greatsword and a large health pool. Evade three distinct, telegraphed attacks, defeat it and verify it never appears through random spawns. Reserve its permanent location for a future dungeon. |
| RPG-191 | Let Warriors and Mages vault fences | Robert | ![Done] | 15, 27 | Both classes can vault a low fence from either side and land on clear ground. Check that they still cannot jump in open terrain and that Rogues retain their jump. |
| RPG-193 | Give sprinting a forward lean and stamina cost | Robert | ![Done] | 15, 38 | Hold Shift while moving. The character leans farther forward than when jogging and spends stamina while sprinting. Check that exhaustion ends the sprint and that stamina recovers at normal pace. |
| RPG-224 | Charge 30 stamina per Rogue jump | Robert | ![Done] | 27, 38 | Allow a grounded jump at exactly 30 stamina, charge once and reject attempts below 30. Preserve wall traversal and other classes’ vaults. |
| RPG-227 | Relax the walking pace | Robert | ![Done] | 105 | Toggle V and compare movement, stride and footsteps. Slow the walk without changing jog or sprint. |
| RPG-231 | Add a Firebolt Staff for Mages | Robert | ![Done] | 52, 61 | Equip the staff on a Mage and cast visible firebolts. Spend mana per shot, hit enemies or vegetation and stop at solid cover. Check co-op. |
| RPG-233 | Burn vegetation and apply Enflamed | Robert | ![Done] | 68, 187 | Ignite bushes, trees and wheat. Leave charred husks, spread between nearby wheat, damage players on contact and trigger Enflamed after sustained field exposure. Verify shared fires. |
| RPG-243 | Share Game Lab Library navigation | Paul | In progress | 208 | Verify explicit category and entry selection, introductions, catalogue, collapsible panels and safe switching across Game Data. |
| RPG-244 | Integrate the shared Game Lab workspace | Paul | In progress | 243 | Test embedded editors, independent sessions, selective saving, completion, safe reload and pinned previews through Game Data. |
| RPG-242 | Populate the road edges and wilderness camps | Robert | ![Done] | 91, 160 | Vary wolf locations by seed. Some roadside camps are empty, others have one to three bandits. Check combat, return travel, safety in towns and shared encounters in co-op. |
| RPG-200 | Animate drinking ale and throwing the empty mug | Robert | ![Done] | 117 | Press G while standing or seated. The character raises the mug to their lips, tips it back to drain the ale, then throws the empty mug onto the floor. Check the sequence from another player's view. |
| RPG-201 | Operate tavern doors with Interact | Robert | ![Done] | 117 | Press F from either side to open or close a door. Walking up to it or away from it leaves its state unchanged. Slow the swing and keep collision aligned with the door throughout. |
| RPG-204 | Add idle breathing and subtle cape movement | Robert | ![Done] | 15, 79, 165 | Watch each class stand still with weapons drawn, sheathed and unequipped. The chest and shoulders rise and fall gently, the feet stay planted and the wind barely stirs the cape. |

### Weapon attack animations

These checks apply to **all weapon animation tasks (RPG-44 through RPG-53)**, including tasks already marked Done.

- **Idle stance and breathing** — Equip and draw the weapon. Check that the stance suits its weight, grip and any off-hand equipment. At rest, the chest and shoulders should rise and fall subtly in a smooth breathing loop while the hands keep their grip.
- **Attacks and recovery** — Verify a **left-to-right swing**, a **right-to-left swing**, an **overhead attack** and a **forward stab** from the character’s perspective. After each attack, check that the character returns smoothly to the same stance and resumes breathing.

See [directional attacks in the idea board](IDEAS.md#riktningsstyrda-attacker) for the proposed controls.

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-44 | One-handed bladed weapon animations | Robert | ![Done] | 25, 40 | The character holds the blade in one hand, slashes and returns to a ready stance. The free hand stays clear of the blade. |
| RPG-45 | One-handed blunt weapon animations | Robert | ![Done] | 25, 40 | The character draws the weapon back, swings through the target and recovers to a one-handed stance with a visible follow-through. |
| RPG-46 | One-handed bladed weapon and shield animations | Robert | ![Done] | 25, 26, 40 | The blade clears the shield during a slash. Holding block raises the shield, and releasing it restores the ready stance. |
| RPG-47 | One-handed blunt weapon and shield animations | Robert | ![Done] | 25, 26, 40 | The weapon clears the shield during the backswing and strike. The character can raise the shield to block and lower it to attack again. |
| RPG-98 | Author the greataxe overhead chop | Paul | ![Done] | 48, 86 | Check the coiled lift, weight transfer, two-handed chop and recovery across body sizes. Preserve other attacks. |
| RPG-48 | Great axe animations | Robert | ![Done] | 25, 40 | Both hands stay on the haft through the windup, heavy chop and recovery to the ready stance. |
| RPG-124 | Build the Combat Lab beta Actions editor | Paul | In progress | 97, 98 | Launch a separate beta, select greataxe actions, edit timing and windows, and scrub or step the preview without changing stable presets. |
| RPG-126 | Prototype the Combat Lab beta Combos tab | Paul | In progress | 97, 98, 124 | Play the great axe heavy chain, inspect example transitions and effects, and return to Actions with edits intact. |
| RPG-127 | Build the Combat Lab beta Config workspace | Paul | In progress | 124, 126 | Browse five Config sections, inspect a read-only weapon moveset, and verify shared cancellation rules and simplified attack controls in the beta. |
| RPG-128 | Tune weapon and attack properties in Combat Lab beta | Paul | In progress | 127 | Edit weapon handling, reach, speed, movement and impact, compare attack results, reset, cancel and reload the saved beta preset. |
| RPG-130 | Add the NPC library and stamina tuning to Combat Lab beta | Paul | In progress | 128 | Filter game NPCs, save beta-only edits, select weapon-specific attacks and inspect stamina spending during playback. |
| RPG-131 | Add training dummy and shared Playtest settings to Combat Lab beta | Paul | In progress | 130 | Fight a configurable dummy, adjust temporary test settings and effects, reset the arena and browse NPC and encounter prototypes. |
| RPG-132 | Test game NPCs and monitor their behaviour in Combat Lab beta | Paul | In progress | 131 | Run stationary and active enemies and real civilian routines, inspect live state and event history, adjust shared settings and reset tests. |
| RPG-133 | Restore knight sparring and gameplay controls in Combat Lab beta | Paul | In progress | 132 | Play with the game camera and movement, configure both fighters, face the original knight AI and follow the sparring history. |
| RPG-134 | Add group encounters to Combat Lab beta | Paul | In progress | 133 | Build a mixed group, try five formations against existing AI, reset and inspect encounter and individual behaviour. |
| RPG-154 | Connect Game Lab properties and stats to their owners | Paul | In progress | 152 | Inspect Frostbite, Erik and skill contributions independently. Verify optional stats, inheritance, reload and publication without changing existing definitions. |
| RPG-152 | Review drafts and publish Game Lab changes together | Paul | In progress | 151 | Verify confirmation, bulk review, dependency and impact previews, atomic publication and assisted unpublishing with isolated drafts. |
| RPG-151 | Support local and reusable Game Lab entries | Paul | In progress | 150 | Verify stable promotion, independent copies, nested conditions, impact checks and one roll per shared effect after reload. |
| RPG-150 | Inherit individual Game Lab list entries | Paul | In progress | 149 | Verify per-source selections, overrides, conflicts, selective resets, reload and publication without changing existing items. |
| RPG-149 | Publish individual Game Lab definitions | Paul | In progress | 148 | Isolate gameplay from drafts, migrate snapshots, validate dependencies and verify compare, restore and failed writes. |
| RPG-148 | Establish a clean Game Lab beta baseline | Paul | In progress | 147 | Preserve axe settings, animations, characters and Playtest while retiring unused examples and obsolete migrations. Verify references and regression suites. |
| RPG-147 | Separate Game Lab data schemas, navigation and editor configuration | Paul | In progress | 146 | Verify versioned migrations, reusable property groups, unchanged existing definitions, references, inheritance and publishing. |
| RPG-146 | Share Game Lab definitions through Git | Paul | In progress | 145 | Discover UUID-named resources, migrate content and links, verify independent Git additions and separate publication. |
| RPG-145 | Persist Game Lab definitions as Godot resources | Paul | In progress | 144 | Migrate drafts and published references, verify stable UUIDs, editing, reload and publication. |
| RPG-144 | Create armour, materials and armour types in Game Lab | Paul | In progress | 143 | Create linked definitions inline, verify inherited protection and traits, local overrides, saving, undo and older drafts. |
| RPG-143 | Streamline weapon creation and track proficiency by weapon type | Paul | In progress | 142 | Filter weapons and types, create an inherited weapon directly in the editor and verify independent character scores and item-specific rewards. |
| RPG-142 | Retire Fighter ranks from Game Lab | Paul | In progress | 141 | Use proficiency profiles and scores for generation, migrate older drafts and verify the character editor. |
| RPG-141 | Edit shared proficiency profiles and weapon rewards | Paul | In progress | 140 | Edit levels and skill pools, preview unique rewards, verify inheritance and local overrides, and restore shared rules. |
| RPG-140 | Build Game Lab weapon type and weapon creation | Paul | In progress | 138 | Create an independent or inherited type, configure property groups, create a weapon from one type list, and verify local changes, restore, save and cancel. |
| RPG-138 | Add the Game Lab animation library | Paul | In progress | 137 | Browse existing great axe animations by category, preview and save compatible variations per skill or weapon, restore inheritance and open the creation and registration guide. |
| RPG-137 | Simplify Game Lab editing and scope Actions | Paul | In progress | 135 | Select a weapon or type, filter its actions, edit inherited values locally and restore them without changing other weapons or existing drafts. |
| RPG-135 | Build Game Lab and shared RPG data | Paul | In progress | 134 | Edit and validate shared definitions, override moves per weapon, inspect character stats, preview and playtest a draft and load published data in game. |
| RPG-97 | Combat animation framework and greataxe testing panel | Paul | ![Done] | 48, 66, 86 | Tune four greataxe attacks, inspect contact and trajectory at reduced speed or frame by frame, and verify default combat and other weapons still work. |
| RPG-49 | Great sword animations | Robert | ![Done] | 25, 40 | Both hands stay on the hilt as the character turns into a sweeping cut and brings the sword back to the ready stance. |
| RPG-50 | Single dagger animations | Robert | ![Done] | 25, 40 | The character makes a quick, close-range thrust and pulls the dagger back into a compact stance. The other hand stays free. |
| RPG-51 | Dual dagger animations | Robert | ![Done] | 25, 40 | Attacks alternate between hands. Each dagger follows its own hand and both return to the ready stance without crossing through each other. |
| RPG-52 | Staff animations | Robert | ![Done] | 25, 40 | The character holds the staff at rest, brings it forward to attack and returns to the ready stance without the shaft passing through the body. |
| RPG-53 | Dual-wielded staff and one-handed blade animations | Robert | ![Done] | 25, 40 | The character holds one weapon in each hand. Verify that blade slashes and staff attacks clear the other weapon and return to the dual-wield stance. |

## 5. Game systems

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-226 | Improve rain depth and motion | Robert | ![Done] | 74, 211 | Compare light and heavy rain against bright sky and dark ground. Vary droplet appearance, wind, depth and impacts while respecting shelter. |
| RPG-229 | Hide equipped headgear | Robert | ![Done] | 14, 110 | Toggle a checkbox on the inventory head slot. Restore hair, keep armor stats and remember the choice for that character, including in co-op. |
| RPG-232 | Recover mana slowly outside spell use | Robert | ![Done] | 111, 161 | Stop casting and watch mana return gradually to its cap. Recovery pauses during channeling and repeated casts. |
| RPG-234 | Add quiet fire ambience | Robert | ![Done] | 117, 197 | Convert campfire.mp3 to a looping Ogg. Listen near road campfires and tavern hearths, then move away or mute effects. |
| RPG-235 | Add town fountain ambience | Robert | ![Done] | 199 | Convert water_fountain.mp3 to a looping Ogg and verify gentle local sound at town fountains with distance falloff. |
| RPG-237 | Keep charred trees smoking | Robert | ![Done] | 233 | Let a tree burn out. Smoke rises from the blackened trunk for at least 120 seconds afterwards, then clears. Check a return trip. |
| RPG-238 | Still the branches of burned trees | Robert | ![Done] | 233 | Compare a burned tree to a living neighbour during a gust. The charred trunk and branches hold still. |
| RPG-239 | Suppress wildfire in rain | Robert | ![Done] | 74, 233 | Rain puts out active vegetation fires, halts field spread and prevents new ignitions while raining. Unburned crops can catch again after it clears. |
| RPG-215 | Open Settings from the game menu | Robert | ![Done] | 30 | Press Esc in solo and co-op. Change settings, test display rollback and return to the same session with the correct mouse and pause state. |
| RPG-216 | Replace placeholder rainfall | Robert | ![Done] | 74 | Loop the supplied `relaxing-rain.mp3` as `rain.ogg` during rain. Verify fades, shelter and the Sound effects slider. |
| RPG-217 | Replace placeholder river audio | Robert | ![Done] | 195 | Loop the supplied river recording near crossings and fade out as the listener walks away. |
| RPG-218 | Play the gulp sound when drinking ale | Robert | ![Done] | 200 | Hear the supplied glugg recording once while a standing or seated character tips the mug, including nearby guests. |
| RPG-220 | Carry wetness and drips out of water | Robert | ![Done] | 186 | Wade out onto dry land. Soaked legs and boots glisten and drip briefly, then dry. Shallow water leaves the upper body dry. |
| RPG-221 | Replace rigid red cairn flags | Robert | ![Done] | 203 | Inspect the small red flags atop stone piles. Cloth stays pinned at the pole while the free edge flows with wind. |
| RPG-30 | Settings menu | Robert | ![Done] | 03 | The player can open Settings from the main menu, apply or cancel changes, and see saved preferences after restarting the game. |
| RPG-31 | Display driver selection (DirectX 12, Vulkan, OpenGL) | Robert | ![Done] | 30 | Settings offers only drivers supported on the current system. Verify that the game uses the selected driver after restart and falls back safely if it becomes unavailable. |
| RPG-119 | VSync and frame rate limits | Robert | ![Done] | 30 | Let players toggle VSync and select a frame rate cap or Unlimited. With VSync off, measure FPS in a scene that can exceed the cap. Check that the selected cap still applies when VSync is enabled and that both settings survive a restart. |
| RPG-120 | FSR upscaling | Robert | ![Done] | 30 | Offer FSR quality presets and an Off option on supported renderers. Compare the same scene at native resolution and with FSR enabled. Verify that the HUD stays sharp, the choice persists and unsupported configurations fall back safely. |
| RPG-153 | Sharpening and bloom | Robert | ![Done] | 30 | Adjust sharpening from 0 to 100 and toggle bloom independently. Compare bright lights and fine details on OpenGL and Forward+ with and without FSR. Check the HUD, Apply, Cancel and restart. |
| RPG-121 | Volume settings | Unclaimed | Open | 30 | Add a master volume control alongside the existing Music and Sound effects sliders. Verify that master volume affects both channels, each slider mutes at zero, Cancel restores previous levels and Apply saves them across restarts. |
| RPG-122 | Display resolution selection | Unclaimed | Open | 30 | Extend the resolution picker to include the active monitor’s native resolution and supported aspect ratios. Distinguish window size from fullscreen render resolution. Check that the UI fits, unconfirmed changes revert and saved choices fall back safely on a different monitor. |
| RPG-123 | Camera shake choice | Unclaimed | Open | 07, 30 | Let each player turn camera shake on or off. Trigger the same impact with both settings and verify that Off removes shake without changing aim or camera controls. Check that the preference survives a restart and does not affect other co-op players. |
| RPG-129 | Smooth rendering and show party loading progress | Robert | ![Done] | 08, 22, 125 | Compare first visits and repeat runs on the same route. Show each player’s loading progress on all lobby launches. Check that two to four players enter together and a disconnect cannot strand the party. |
| RPG-32 | Multiplayer Messages | Unclaimed | Open | 08 | Players can send text messages to their party. Each connected player sees the sender’s name and message exactly once. |
| RPG-33 | HUD Interface | Robert | ![Done] | 24 | Show the active character’s name, class, health, stamina, mana and an XP bar. Show key hints for walking (V), running (hold Shift), drawing or sheathing a weapon (H) and inventory (I). Show Skills (K), Spell Book (B) and Character (P) shortcuts. Verify that switching characters updates the HUD and each co-op player sees their own details. |
| RPG-110 | Character, Skills and Spell Book screens, HUD and lobby | Robert | ![Done] | 08, 24, 33, 34, 37 | Open Character (P), Skills (K) and Spell Book (B) from play. Inspect gear and preview moves. Assign, swap and clear placeholder Sweep and Trauma Attack on Q/E per character. Check F pickup, H draw, the Mage spell and empty book states, live HUD, safe return to play and four-player lobby controls. |
| RPG-111 | Dimension Door prototype | Robert | ![Done] | 24, 33 | Only a Mage can ready the spell and hold the mouse to channel. Place a fixed entrance and steer a hovering exit with mouse aim and wheel distance. Verify solid obstruction, close-door suppression, two-way player travel without loops, movement lock, mana exhaustion and release in solo and co-op. |
| RPG-161 | Mage Stasis | Robert | ![Done] | 110, 111 | Channel Stasis on a small monster, animal or humanoid. Freeze movement and the current pose, root the Mage and drain mana quickly. Check release, depletion, interruption and boss immunity. |
| RPG-37 | Escape menu | Robert | ![Done] | 03 | Press Esc during gameplay to fade the background darker, show Resume and Quit, and release the mouse cursor. Menu clicks must not trigger gameplay actions. Resume or Esc fades the scene back in and recaptures the mouse. Quit returns to the main menu with the cursor free. |
| RPG-42 | Restore main menu layout at startup | Robert | ![Done] | 03 | Only the menu actions appear at startup. Controls opens separately and the character picker covers the full screen. |
| RPG-43 | Cloth simulation for cloaks | Robert | ![Done] | 14 | An equipped cloak swings as the player runs and turns, then settles when they stop. Check that it stays attached at the shoulders and clears the legs across character sizes. |
| RPG-167 | Audit Game Lab wording and guidance | Paul | In progress | 166 | Review all five tabs, verify examples, draft and publication wording, and record usability findings without changing game data or mechanics. |
| RPG-165 | Cloak and cape improvements and stats | Robert | ![Done] | 74, 88, 108 | Show rain protection in cape stats. Apply a debuff only while the player is outdoors in the rain without a cape. Clear it when the player equips any cape, goes indoors or the rain stops. Verify that removing the cape outdoors in the rain reapplies it. Fit three lengths to the wearer. Short capes reach the thighs and medium capes reach the calves. Both move slightly in the wind. Long capes drag lightly on the ground behind the player and barely react to wind. Offer at least eight colors for each cape length and every hood. Leave symbols and patterns for a later pass. |
| RPG-54 | Gore, dismemberment and blood effects | Robert | ![Done] | 25 | On a damaging slash, blood sprays from the impact point along the angle of the weapon’s swing and splatters on the ground. A cut across an enemy’s limb leaves a bloodied line with a wet sheen at the same angle. Bladed weapons accumulate visible blood with each damaging hit. A killing blow can sever the struck limb or take off the enemy’s head, depending on where the blow lands. Severed limbs and heads ooze blood and form small puddles beneath them once they stop moving. Verify that misses trigger none of these effects and all co-op players see the same dismemberment. |
| RPG-107 | Jugular cuts and player blood decals | Robert | ![Done] | 54 | A lethal blade cut near the neck or head can leave the head attached and spray blood. The spray marks nearby players it hits, including worn armor. Distant players stay clean. Verify the shared outcome in co-op and respect each player’s Gore setting. |
| RPG-65 | Loot chests | Unclaimed | Open | 64 | Opening a chest shows its contents and prevents other players from viewing or taking its loot while the screen is open. If loot remains when the player closes the screen, another player can open the chest and see the remaining items. After the last item is taken, the chest stays visible until the looting player closes the screen, then disappears in a puff of smoke for everyone. |
| RPG-67 | Melee sound effects | Robert | ![Done] | 25, 44, 55 | Import the combat sounds as Ogg Vorbis. Punches and sword strikes play a flesh impact when they hit the imp, including a killing blow. A missed attack plays one short woosh. |
| RPG-68 | Procedural world generation | Robert | ![Done] | 03 | Generate varied layouts with forests, open fields, farmland, meadows and a small, simple village whose buildings cannot be entered. Blend terrain naturally across area boundaries. Route a continuous road through the connected areas and the village, following gentle slopes and mountain passes. Use mountains as natural movement barriers. Place a traversable bridge wherever the road crosses a river. Generate several layouts and walk each route end to end to check for gaps, abrupt elevation changes or blocked crossings. |
| RPG-72 | Reflections in water | Robert | ![Done] | 68 | River surfaces reflect the sky and nearby scenery. Walk along a riverbank and across a bridge to check that reflections follow the camera without flickering or spilling onto land. |
| RPG-73 | Multi-mesh grass | Robert | ![Done] | 30, 68 | Extend the valley’s existing MultiMesh grass batches to cover meadows and field edges. Verify that grass stays off roads and water and that the Grass effect setting toggles it without hiding crops or trees. |
| RPG-74 | Randomized weather system | Robert | ![Done] | 03 | Weather changes at random intervals with gradual transitions between clear skies, clouds and rain. Verify that co-op players see the same weather and transitions. |
| RPG-76 | Gameplay mouse capture | Robert | ![Done] | 37, 14 | Keep the cursor captured for camera movement after switching windows. Release it for inventory and menus and restore it when play resumes. Check editor play on KDE Wayland. |
| RPG-77 | Trauma feedback and multiplayer enemy health | Paul | ![Done] | 75 | A successful Trauma strike plays a sound and pink burst on both peers. Show raider HP from spawn through combat and after respawn. |
| RPG-78 | Footstep sounds by surface | Robert | ![Done] | 06 | Walk from grass onto dirt, wood and stone. Each footfall should match the surface underfoot and the pace of walking, sprinting or sneaking. Check that footsteps stop while standing still or airborne and that nearby co-op players hear them too. |
| RPG-80 | Recorded wood and water footsteps | Robert | ![Done] | 78 | Play recorded wood footsteps on bridge decks and splashes while wading in rivers. Verify that stepping back onto a dry bank restores dirt sounds. |
| RPG-84 | Armor impacts and blade draws | Robert | ![Done] | 67, 71, 79 | Hear varied metal impacts on armor and a matching draw sound for the sword, dagger and greatsword. Check spatial audio, SFX mute and co-op playback. |
| RPG-186 | Show rain on gear, ground and water | Robert | ![Done] | 72, 74 | Wetness shaders darken exposed gear and ground and add a damp sheen. Puddles form and grow during rain. Raindrops make ripples in rivers and puddles. Check that surfaces dry and puddles recede once the rain stops. |
| RPG-187 | Make tall foliage react to passing players | Robert | ![Done] | 112 | Walk and run through wheat fields and bushes. Nearby stems and branches bend away from the player, then settle back into their wind motion. Distant plants continue swaying normally. |
| RPG-188 | Add a UI window scale setting | Robert | ![Done] | 30, 110 | Offer 50%, 75%, 100% and 125%. Match the current window size at 125%. Check that controls stay visible and clickable at all four scales and that the selection survives a restart. |
| RPG-189 | Give water a bluer tint | Robert | ![Done] | 72 | Compare the same river and crossing in sunlight and overcast weather. Water should look distinctly bluer while retaining reflections and visible shallows. |
| RPG-190 | Extend visible grass coverage | Robert | ![Done] | 73 | Look across a meadow from a hill and walk downhill. Render grass farther away or blend in a distant grass effect so there is no obvious cutoff. Respect the Grass effect setting. |
| RPG-195 | Add quiet river ambience | Robert | ![Done] | 72 | Listen for soft rippling water at a riverbank and on a bridge. The sound fades with distance and follows the Sound effects volume setting. |
| RPG-196 | Apply underwater visuals and audio to the camera | Robert | ![Done] | 07, 72 | Move the camera through the waterline while the character stays still. Submersion changes the screen tint and muffles sound. Both effects clear as soon as the camera resurfaces. |
| RPG-197 | Improve campfire, torch and gate bonfire effects | Robert | ![Done] | 99, 115 | Inspect a campfire, a carried torch and a gate bonfire after dark. Give each a suitably sized moving flame, rising embers and flickering light. Check that the flame follows a moving torch. |
| RPG-198 | Retire Explore Valley from the main menu | Robert | ![Done] | 42, 91 | Remove the Explore Valley option. Check that mouse and keyboard navigation reach North Road and that starting it loads the connected world. |
| RPG-203 | Animate flags across the world | Robert | ![Done] | 99 | Check roadside and settlement flags in calm weather and gusts. Keep each flag attached to its pole while the free edge ripples with the wind. |

### Connected world

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-219 | Make churches enterable | Robert | ![Done] | 99 | Walk through the church entrances, explore the interiors and return to the street. Verify collision and shelter on mirrored layouts. |
| RPG-89 | Fixed world map and first four connected zones | Robert | ![Done] | 68, 72, 73 | Walk a continuous road through three distinct farmland zones into a fourth, safe sanctuary. Keep zone IDs, names, connections, danger and required landmarks fixed across sessions. Verify different seeds vary the layout, the same seed replays it, and walking back preserves it. Reserve sites for encounters and vendors. |
| RPG-90 | Modular terrain and biome generation | Robert | ![Done] | 89 | Make terrain, field, water, vegetation and settlement rules configurable per zone. Generate a woodland and a mountain pass alongside the farmland profiles. Verify required crossings, landmark clearances and matching terrain edges over multiple seeds. |
| RPG-113 | Seeded cave prototype | Linus | ![Done] | 90 | Generate a small connected cave in North Road. Replay and vary the layout by seed, and walk between the surface and every chamber without loading screens or collision gaps. |
| RPG-115 | Cave camera and equippable torch | Linus | ![Done] | 07, 14, 113 | Keep the camera inside cave walls and ceilings. Equip the torch through inventory in a hand with appropriate weapon and shield trade-offs; verify lighting, equipment changes, saves and existing controls. |
| RPG-91 | Seamless transitions and zone streaming | Robert | ![Done] | 90 | Preload approaching zones and unload distant ones. Walk through passes in both directions without loading screens, gaps, stalls or duplicate objects. Check that the active zone and its neighbors stay within a measured memory budget and that revisits restore changes. |
| RPG-92 | Procedural points of interest | Unclaimed | Open | 90 | Place seeded camps, ruined structures and roadside encounters with stable IDs, clear patrol and loot sites, and paths to the road. Check that optional sites vary and never overlap roads, water, other landmarks or sanctuaries. |
| RPG-93 | Enemy populations and patrols | Unclaimed | Open | 18, 92 | Populate encounter sites by zone difficulty. Check patrol, pursuit, return and defeat at a camp. Prevent hostile spawns in safe zones and preserve cleared camps on revisits within a session. |
| RPG-109 | Named bosses | Unclaimed | Open | 93 | Give encounters outside safe zones a chance to spawn a miniboss. Most minibosses are larger, stronger variants of ordinary enemies. Choose a name at random from a list put together by Robert, Linus and Paul, and show it above the boss’s health bar. Across several world seeds, verify that encounters and names vary, that a boss keeps its name on revisits, and that a larger variant has more health and deals more damage than its ordinary counterpart. |
| RPG-94 | Sanctuary protection, services and checkpoints | Unclaimed | Open | 14, 17, 93 | Stop enemy pursuit at safe boundaries. Trade with vendors, repair equipment, rest and respawn at a discovered checkpoint. Verify services are present across seeds and cannot be used from hostile territory. |
| RPG-95 | World map interface | Unclaimed | Open | 89 | Show fixed names, connections, discovery, safety, player location and known destinations. Walk forward and back across boundaries and verify the marker and discoveries update without exposing undiscovered encounters. |
| RPG-96 | Multiplayer world and session state | Unclaimed | Open | 09, 11, 91, 93, 94, 95 | Share the host seed, zone identities, discoveries, enemies, loot and quest state. On two computers, verify independent cameras and movement, simultaneous travel in different zones, backtracking and late joining without duplicated rewards. |
| RPG-99 | North Road scenery, multiple exits and Highhaven | Robert | ![Done] | 89 | Give several areas a choice of exits. Follow signed routes through Briar Glen or Ember Ridge, rejoin the main road, and reach Highhaven through its side gate. Vary scenery and approaches by seed. Check the market, safe boundaries, clear routes in both directions and reproducible layouts. |
| RPG-117 | Highhaven tavern | Robert | ![Done] | 08, 99, 100 | Enter the sanctuary tavern, sit at candlelit tables with patrons and meet a bartender with responsive clothing. Buy frothy ale for yourself or a round for the party. Verify shared seats, payment and mugs on the bar in solo and co-op. |
| RPG-118 | Life along the sanctuary road | Robert | ![Done] | 99, 100, 117 | Populate Highhaven and two new safe towns with walking residents, working villagers and rooftop crows across seeded layouts. Follow the road through progressively grayer, war-damaged settlements. Check the last town’s walls, guards, carts of the dead, graves, grieving woman, wounded soldiers and feeding crows. |
| RPG-125 | Reduce stutter at the Amber Hart | Robert | ![Done] | 117, 118 | Measure the same seeded approach, entrance, bar and seating before and after the fix. Keep the tavern lively and check movement, seating and drink service in solo and co-op. |
| RPG-112 | North Road and Explore Valley environment art and performance | Robert | ![Done] | 68, 72, 73, 90, 99 | Compare seeded views of farmland, woodland, mountain passes, settlements and both rivers. Improve lighting, foliage and surfaces. Retain safe crossings, seed replay, wind, reflections and graphics settings. Measure frame times, draws and memory against the same views before the change. |
| RPG-194 | Generate open and locked buildings with low-level loot | Robert | ![Done] | 19, 65, 90 | Across several seeds, find enterable buildings such as barns with an open entrance or a locked door. The locked variant requires lockpicking. Both variants contain a reachable chest with low-level gear. |
| RPG-202 | Generate the map from the terrain and mark points of interest | Robert | ![Done] | 90, 92, 95 | Hold M and compare roads, rivers and landmarks with the generated terrain. Mark undiscovered off-road points of interest with `?`. Follow a marker to its site, reroll and verify that the map matches the new layout. Replaying a seed restores its map. |

## 6. Assets

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-160 | Goblin, dire wolf, bandits and giant rat | Robert | ![Done] | 18, 55 | Face an imp-sized goblin, a dire wolf, melee and ranged human bandits and a giant rat in Combat Practice. Check that each idles, moves and attacks, with hits timed to the animation. |
| RPG-159 | Sculpt the Cinder King’s face | Robert | ![Done] | 155 | Give Gorgomoth a fearsome expression with detailed eyes, skin and jaws. Compare the awakening, roar and combat views from several angles and verify the attacks still work. |
| RPG-55 | Low-level demon enemy | Robert | ![Done] | 03 | Create a small, bipedal, imp-like demon with red skin, horns and a hatchet. In Godot, verify that the standing idle and walking animations loop smoothly and that the attack animation swings the hatchet and returns to idle. Verify that a new imp spawns every 30 seconds in Combat Practice. |
| RPG-56 | Placeholder sword | Robert | ![Done] | 40 | Fit a one-handed sword to the player model in Godot. Check that the hand wraps around the grip between the guard and pommel. |
| RPG-57 | Placeholder axe | Robert | ![Done] | 40 | Fit a one-handed axe to the player model. Check that the hand grips the haft and the cutting edge faces the direction of the swing. |
| RPG-58 | Placeholder greatsword | Robert | ![Done] | 40 | Verify that both hands fit on the grip and that the longer blade is easy to distinguish from the one-handed sword in the gameplay camera. |
| RPG-59 | Placeholder greataxe | Robert | ![Done] | 40 | Check that the haft is long enough for a wide two-handed grip and that the axe head clears the upper hand. |
| RPG-60 | Placeholder shield | Robert | ![Done] | 40 | Fit the shield to the off hand. Check that the face points outward and the rim clears the forearm in a blocking pose. |
| RPG-61 | Placeholder staff | Robert | ![Done] | 40 | Fit the staff to the player model. Check that the hand closes around the shaft and the base clears the ground when held upright. |
| RPG-62 | Placeholder dagger | Robert | ![Done] | 40 | Check that the grip fits either hand and the short blade is easy to distinguish from the sword in the gameplay camera. |
| RPG-63 | Placeholder mace | Paul | ![Done] | 40 | Fit a one-handed mace to the player model. Check that the hand wraps around the grip and the blunt head is easy to distinguish from the axe in the gameplay camera. |
| RPG-64 | Placeholder loot chest | Robert | ![Done] | 03 | Place the chest beside the player in Godot to check its scale. Verify that it sits flat on the ground and the lid can pivot open on its hinges without moving the base. From the gameplay camera, check that the chest glows and sparkling pixie dust drifts upward from it. |
| RPG-106 | Fitted leather armor and medieval hood | Robert | ![Done] | 87, 101 | Fit a complete leather set to both genders and all three classes, including extreme body settings. Replace the cosmetic hat with a hood. Check motion, mixed outfits, inventory, saves and co-op. Document the fitting method for future sets. |
| RPG-108 | Fitted armor collection, robes and cloak physics | Robert | ![Done] | 43, 85, 101, 106 | Fit iron chain, iron scale, samurai, iron plate, steel plate and robes to all classes, genders and custom builds. Give each a distinct silhouette and icons. Simulate cloth with pinned shoulders, body contact and weapon clearance. Check motion, mixed outfits, inventory, saves and co-op. |
| RPG-87 | Character sculpt and skin detail | Robert | ![Done] | 40, 86 | Compare the face, beard and textured skin in the editor and game. Check muscle definition, the female-only breast size slider, fitted clothing, saves and co-op. |
| RPG-208 | Simplify Game Lab weapon navigation | Paul | In progress | 207 | Verify automatic collapse, pinning, session preferences, independent section groups and Field Guide behaviour. |
| RPG-207 | Open the weapon editor from the Game Data list | Paul | In progress | 206 | Select a weapon directly, switch safely between weapons and verify editing, saving and returning to the list. |
| RPG-206 | Complete the Game Lab condition editor | Paul | In progress | 205 | Verify the condition authoring workflows, shared calculations, isolated examples, persistence and regression checks. |
| RPG-205 | Complete the Game Lab modifier editor workflow | Paul | In progress | 172 | Verify shared inputs, targeting, comparisons, disabling, undo, saved drafts and clean shutdown with the Iron Great Axe. |
| RPG-100 | Female character shapes, walk and hairstyles | Robert | ![Done] | 15, 87 | Refine the female body, face and walk across all three classes. Try new hairstyles in motion and with a hat and cloak. Verify fitted outfits, saved characters and co-op appearances. |
| RPG-172 | Fix Game Lab shutdown leaks | Paul | In progress | 171 | Check normal exit and repeated Iron Great Axe visits. Verify clean shutdown in the modifier and weapon UI tests and run smoke checks. |
| RPG-171 | Build the local Game Lab modifier editor | Paul | In progress | 169 | Create modifiers from properties without a library. Verify inheritance, independent ranges, damage origin, proportional conversion, previews, save and isolated publication. |
| RPG-169 | Build the Game Lab weapon editor | Paul | In progress | 167 | Verify Iron Great Axe properties, skills, traits, linked effects, variants, filtering and validation. Test inheritance, cancellation and draft reload without changing the published library. |
| RPG-168 | Refine the female character face | Robert | ![Done] | 100 | Compare the face from the front and at an angle in the character editor. Check face shapes, skin, hairline, eyes, blinks, lip profile, saved characters and equipment. |
| RPG-116 | Highhaven shopkeepers and market props | Robert | ![Done] | 99 | Give the Outfitter and Provisions keeper distinct civilian clothes. Inspect both stalls up close for detailed goods, fittings and signs. Check greetings, vendor sites and access across seeds. |
| RPG-192 | Give daggers more realistic proportions and materials | Robert | ![Done] | 62, 83 | Refine the blade, guard and grip to match the other medieval weapons. Equip one dagger, then a pair. Check that the blades remain distinct from swords and fit the Rogue's reverse grip. |
| RPG-199 | Upgrade Highhaven's fountain | Robert | ![Done] | 99 | Refine the basin, stonework and flowing water to match the detail of the surrounding market. On a seed with a fountain, inspect it from street level and up close for visible seams or floating parts. |

## 7. Playtest bugs

| ID | Task | Claimed by | Status | Depends on | Completion check |
| --- | --- | --- | --- | --- | --- |
| RPG-223 | Lock airborne movement to takeoff velocity | Robert | ![Done] | 27, 15 | Jump from rest, a walk, a jog or a sprint. Press, turn, release or change pace in midair without changing horizontal velocity. Landing restores control. |
| RPG-225 | Prevent feet clipping through long cloaks | Robert | ![Done] | 43, 165 | Check boots and bare heels during walking, jogging, sprinting, takeoff and landing across body sizes. The hem clears the moving legs. |
| RPG-228 | Show wetness on bridge planks and stone | Robert | ![Done] | 186 | Compare a dry bridge with rain and gradual drying. Check the wood deck and stone supports from the road and the bank. |
| RPG-230 | Animate the ponytail | Robert | ![Done] | 40, 100 | The tie stays attached while the hair trails, swings on jumps and settles after landing. Check local and remote characters. |
| RPG-236 | Remove church stonework flicker | Robert | ![Done] | 219 | Look up under the entrance arch and move past the interior wall emblem. Inspect both mirrored layouts for overlapping surfaces. |
| RPG-240 | Let every grain field catch fire | Robert | ![Done] | 233 | Fire into successive fields along the North Road, including barley and flax. Check spread within each plot, after travel and in co-op. |
| RPG-241 | Show ponytail follow-through during a Rogue jump | Robert | ![Done] | 230 | Run and jump with the Ponytail cut. Watch it swing with each stride, lift during the fall and settle after landing. Check from the gameplay camera with and without a cape. |
| RPG-209 | Fit the torch flame to the cup | Robert | ![Done] | 197 | View a carried torch from behind and from the side. The base of the fire fits the metal rim at rest and in motion. |
| RPG-210 | Apply UI scale to the in-game HUD | Robert | ![Done] | 188 | Change the scale from 50% to 125%. Gameplay panels and key hints resize around their anchors. The title menu retains its original layout. |
| RPG-211 | Keep rain visible outside cover | Robert | ![Done] | 186 | Stand below an arch, gate and awning. Rain falls on exposed ground nearby while the player and sheltered space stay dry. |
| RPG-212 | Wet NPC clothing in rain | Robert | ![Done] | 186 | Compare a resident outside in rain with one under a roof. Wet fabric darkens, catches the light and dries under shelter. |
| RPG-213 | Remove bright distant bloom spots | Robert | ![Done] | 153 | Look down the road in fog and rain. Distant lamps and effects fade with distance while nearby lights retain a soft glow. |
| RPG-214 | Lower the staff ready pose | Robert | ![Done] | 52 | Hold a solo staff upright with separated grips and a low butt. Check movement, guard, attacks and the return to idle. |
| RPG-173 | Stop footprints glowing with bloom enabled | Robert | ![Done] | 153 | Leave tracks in the snow at Frostgate Pass and toggle bloom. The prints stay visible without a luminous halo and fade naturally in both modes. |
| RPG-174 | Replace the sped-up walk with a proper jog | Robert | ![Done] | 15, 105 | Hold W at the default pace. Check for bent elbows, a brief airborne phase and footfalls that match travel speed. Compare the jog with walking (V) and sprinting (Shift) on all three classes. |
| RPG-175 | Reduce the Rogue's floaty jump | Robert | ![Done] | 27 | Compare jumps from the same flat spot. Keep the current peak height while shortening the time in the air and giving the descent more weight. |
| RPG-176 | Make weather changes less frequent | Robert | ![Done] | 74 | Compare equal-length trips on the same seed at normal speed. Clear, cloudy and rainy spells should last longer, with fewer transitions. Verify gradual changes and a shared forecast in co-op. |
| RPG-177 | Prevent a Rogue T-pose on consecutive jumps | Robert | ![Done] | 27 | Press Space again immediately on landing. Repeat at rest and while moving. Each landing flows into the next takeoff without a frame in the T-pose. |
| RPG-178 | Soften overpowering footsteps | Robert | ![Done] | 78, 80 | Lower footstep volume or soften the samples. Walk and sprint from grass onto wood and into water. Surface changes should remain audible without drowning out nearby sounds. |
| RPG-179 | Prevent NPCs popping into view at close range | Robert | ![Done] | 91, 118 | Approach residents along a clear street, back away and return. Render NPCs farther away or fade them in so none suddenly appear beside the player. |
| RPG-180 | Restore collision on generated roofs | Robert | ![Done] | 90, 164 | As a Rogue, jump or climb onto different roof shapes across several seeds. Land and walk on the visible slopes and ridges without passing through them. |
| RPG-181 | Add missing awning collision | Robert | ![Done] | 99, 164 | Jump onto an awning as a Rogue and cross its edges. The surface supports the player, blocks jumps through it from below and leaves room to walk underneath where clearance allows. |
| RPG-182 | Fix sanctuary well water and z-fighting | Robert | ![Done] | 72, 118 | Apply a water shader to the well surface. Circle each well and look down into it from different distances. The water and masonry should remain stable without overlapping surfaces flickering. |
| RPG-183 | Remove the Walking popup | Robert | ![Done] | 105 | Toggle walking with V, stop and start again. The selected pace still works without displaying a Walking popup. Check that the Sneaking indicator still works. |
| RPG-184 | Connect walls to both sides of the Frostgate Pass gate | Robert | ![Done] | 99 | Approach the gate from both directions on several seeds. Walls join both sides of the gate to the surrounding terrain without gaps, and the road through the gate stays clear. |
| RPG-185 | Ensure every sanctuary has a tavern | Robert | ![Done] | 117, 118 | The playtest found no tavern in Ashwick or Dunmourn. Visit both towns and Highhaven across several seeds. In every sanctuary, follow a clear route to a tavern, enter and order ale. |

## Blockers and playtest notes

**RPG-209 through RPG-222** — [Second playtest](docs/playtest.md#second-playtest) with six bug fixes and eight additions. Verified on the feature branch with Godot 4.8, OpenGL, Vulkan and up to four local co-op clients.

**2 January 2027** — [13 reported bugs](#7-playtest-bugs) cover RPG-173 through RPG-185. The 19 follow-up tasks (RPG-186 through RPG-204) are grouped under [Gameplay mechanics](#4-gameplay-mechanics), [Game systems](#5-game-systems), [Connected world](#connected-world) and [Assets](#6-assets).

**RPG-173 through RPG-204** — All 32 changes passed their playtest checks on the feature branch. [Watch the clip and replay the checks](docs/playtest.md). Barn locks and shared chests are available in Alder Downs. Loot stays with the current travel kit. Each player discovers map sites independently.

**RPG-168** — Create a **Rogue**, select **Female**, pick the second **Skin tone** and choose **Face presets → Scout**. Compare the [Face tab](docs/screenshots/scout-editor.png) with the [front and three-quarter views](docs/screenshots/scout-portrait.png). On **Details**, try both ends of **Lip fullness** and **Mouth width**. Check the [lip profile](docs/screenshots/scout-lips.png) at rest and [during a smile](docs/screenshots/scout-turn.mp4). Try [hoods and visors](docs/screenshots/scout-headgear.jpg) at maximum eye spacing and nose width. Check the same character [inside the Amber Hart](docs/screenshots/scout-tavern.jpg).

**RPG-16** — Equip [Nightjar](docs/screenshots/nightjar.jpg) for 23% protection. In **Combat Practice → I → [Try relics](docs/screenshots/relics/trial.jpg)**, compare Celestial, Infernal and Death. Use **Set condition** to try [damaged gear](docs/screenshots/relics/borrowed-wear.jpg). Try [mending and dyeing](README.md#armor-condition-and-repair) a mixed outfit. Return the loan before hunting for [personal drops](README.md#very-rare-armor).

**RPG-16** — [See the new sets](docs/screenshots/field-armor.jpg) or [watch the refit](docs/screenshots/field-armor.mp4). Open **I**, point at a piece and hold **Shift** to preview the full set. Release to return to your gear. Equip all five Brigandine pieces and remove the steel half-vambraces to see protection fall from 40% to 36%. A full Cutthroat set gives 20%. Both outfits passed the fit, damage, save and co-op checks.

**RPG-91** — [Watch the first pass](docs/screenshots/north-road-streaming.mp4) or [run with the terrain display](docs/streaming.md). Leave a pouch in Goldfields, run at least 32 metres past the Reedford sign and return to collect it. In co-op, have the guest order a round in Highhaven while the host is away. Check both players can collect their drinks on return. The [measured trips](docs/streaming.md#measured-round-trips) cover every main and side connection in both directions.

**RPG-164** — Press **9** as a Rogue in Combat Practice to try [Kestrel Court](README.md#rogue-climbing) or [watch the crossing](docs/screenshots/kestrel-court.mp4). Try the roofs northeast of Highhaven’s market and the wall walk inside Dunmourn’s south gate in co-op. Sneaking resumes on landing. A later stealth change will let a sneaking Rogue one floor above an enemy or NPC stay hidden even with a clear line of sight.

**RPG-160** — In **Combat Practice**, press **8** for [Blackpine Pass](README.md#blackpine-pass). Try **1–5** and **Space** to compare the [animations](docs/screenshots/blackpine-pass.mp4). Hold **Shift** to inspect contact at quarter speed. Press **Enter** for a duel or **G** for three rounds. Sidestep the goblin’s chop, block the wolf’s bite and move when the archer locks his aim. Verify **R** resets the encounter and **8** returns to the guide.

**RPG-159** — Press **7** in **Combat Practice**, then **Enter** at the gate. Watch the eyes open in three beats and check the [roar](docs/screenshots/cinder-king-face.jpg). Circle him, land a hit from each flank and compare the flinch during **Exposed**. Check that the [three attacks](docs/screenshots/cinder-king.mp4) still connect at the same time.

**RPG-155** — In **Combat Practice**, press **7** to enter the [Cinder Trial](README.md#cinder-trial). Try **Enter** at the gate, dodge the sweep, leave the fissure and outrun three waves of fire. Check the change at 600 HP, defeat him and watch for one chest. **R** retries. Press **7** again and verify the timer and imp packs never summon him. Reserve his permanent placement for the dungeon. Chest contents depend on RPG-65.

**RPG-153** — Open [Effects & audio](docs/screenshots/settings-effects.jpg). Compare the candle halos with Bloom off and on. Drag Sharpening from 0 to 100 and watch the chest trim. Press and hold **Hold for original** to see both effects disabled. Apply and restart, then check the signs and lights in the Amber Hart. Repeat with FSR on Vulkan. The HUD should stay crisp at every setting.

**RPG-112** — [Watch both journeys](docs/screenshots/environment/landscape.mp4) or [compare the 12 views and frame times](docs/environment.md). Try seed 681. Walk through a meadow, wade beside a bridge and leave tracks on Frostgate Pass. All 50 regressions passed. Tested Linux and the Windows export under Wine. Native Windows still needs a playtest.

**RPG-31 / RPG-120** — Vulkan now prepares the North Road materials during loading. In two fresh-cache comparisons on an RTX 4070 SUPER, the slowest frame on first arrival in Dunmourn fell from 947 to 18 ms at native resolution and from 1,394 to 17 ms with FSR Quality. Use [the road test](README.md#the-amber-hart) with seed 667 at 1080p. Compare load time separately from the two laps. Results depend on the driver and hardware.

**RPG-120** — Compare the Amber Hart at [native resolution](docs/screenshots/fsr-native.webp) and [FSR Quality](docs/screenshots/fsr-quality.webp). At 1920 × 1080, the renderer used 1280 × 720 for Quality, 1129 × 635 for Balanced and 960 × 540 for Performance. The HUD matched pixel for pixel on a fixed background. Both exports restored Quality after relaunch. Without Vulkan, Linux opened on OpenGL with FSR off. The Windows build under Wine kept FSR active when it fell back from DirectX 12 to Vulkan.

**RPG-31** — Open the [driver picker](docs/screenshots/settings-drivers.jpg), apply a different driver and restart. The Linux export switched between OpenGL and Vulkan and fell back to OpenGL with Vulkan unavailable. The Windows export under Wine with VKD3D-Proton switched through DirectX 12, Vulkan and OpenGL. Disabling DirectX 12 triggered Vulkan fallback. Native Windows still needs a hardware playtest.

**RPG-119** — Open [Display](README.md#settings) and run `tests/frame_limits.gd` on a real display. On a 60 Hz virtual display with an RTX 4070 SUPER, OpenGL and Vulkan both exceeded 120 FPS uncapped and held 30, 60 and 120 FPS with VSync off. With VSync on, both held 30 FPS capped and about 60 FPS uncapped. Two relaunches preserved the selected limits and VSync states.

**RPG-139** — [Watch the level-up](docs/screenshots/subclasses.mp4) or open **P → Subclasses** at level 9. Earn the remaining XP in Combat Practice. Review a portrait and press **Choose later**. Reopen the gallery, confirm a subclass and restart. Check the [character slots](docs/screenshots/subclass-slots.jpg) and [co-op roster](docs/screenshots/subclass-party.jpg). The third Warrior choice stays locked. Subclass perks are planned for RPG-35.

**RPG-136** — [Watch the warband](docs/screenshots/imp-warband.mp4) or press **T** in Combat Practice. Wound the axeman and leave the shaman alive to see the green heal. Defeat the axeman and let the gold spell finish. He returns at 40/80 HP, picks up the same axe and attacks again. Repeat and interrupt the shaman with a hit. **4**, **5** and **6** call the crossbow imp, shaman and axeman individually.

**RPG-129** — [Watch four players load](docs/screenshots/party-loading.mp4) or [repeat the benchmarks](README.md#the-amber-hart). On a 1080p RTX 4070 SUPER, two solo road laps on seed 667 went from 27 frames over 33.3 ms to zero. First load rose from 12.5 to 29.7 seconds, then took 7.7 seconds on a cached restart. Seed 669 still had a 91 ms frame turning in Dunmourn. A guest in a local four-player party on seed 806756 saw the worst tavern entrance frame fall from 1,395 to 39 ms. Test on separate networks and native Windows next.

**RPG-22** — [Watch the handoff](docs/screenshots/host-migration.mp4) or [check the backup host](README.md#host-migration). Local tests covered host quits, process crashes, consecutive transfers and a missing guest. Linux and Windows builds exchanged hosting under Wine. For the next internet playtest, enable backup UPnP on a guest, confirm the mapping and test migration across separate networks.

**RPG-161** — [Stasis controls](README.md#stasis) · [Spell book](docs/screenshots/stasis-book.jpg) · [Frozen raider](docs/screenshots/stasis.jpg). Try freezing the raider mid-swing and releasing it. Solo checks and local co-op tests with two and four players passed. The giant rat and dire wolf also passed in a separate test with the RPG-160 enemy scenes.

**RPG-111** — [Dimension Door controls and screenshots](README.md#dimension-door). The Mage stays in place during the cast, so use a second character to try travel. Two local instances passed a round trip and an airborne crossing. The prototype only transports players.

**RPG-110** — [Watch the character pages and skill swap](docs/screenshots/character-pages.mp4) or [see all four players](docs/screenshots/coop.png). Try K, drag Trauma Attack to Q, then return to play with Esc. E now performs Sweep with a drawn weapon. F picks up nearby gear and H draws or sheathes. All 49 regression checks passed, including two to four local players. The two assignable skills are placeholders.

**North Road renderer (RPG-110)** — Reproduced the four OpenGL texture warnings from RPG-111 without portals. A single sky per trip cleared the warnings on seed 681 with Dimension Door and kept texture memory steady over two loads of seed 713253.

**RPG-114** — [Watch the Demon Imp](docs/screenshots/imp-combat.mp4) or press **G** in Combat Practice to call three. Try a sword as they approach, counter after the clang, then try a greatsword against a retreating imp. **R** resets the arena. [Compare pack performance](tools/imp/README.md#measure-pack-cost).

**RPG-125** — [Repeat the tavern walk](README.md#the-amber-hart). On a 1080p RTX 4070 SUPER, the longest frame during a first visit fell from 2,158 to 38 ms solo (seed 667) and from 2,204 to 52 ms on a local co-op guest (seed 806756). Direct visits now spend more time loading shaders before play. Compare first and repeat visits separately on other hardware.

**RPG-62** — Reused the existing dagger model and icon. The same grip fits either hand. A second instance supplies the off-hand dagger.

**RPG-18 and RPG-26** — Paul playtested the solo raider encounter in `levels/block_practice.tscn`. The automated encounter checks sneaking, pursuit, hits, blocking, release, dodging and escape. The regular test plane and co-op sessions remain enemy-free.

**RPG-28** — All three classes passed the C-toggle and co-op pose checks. A test observer using `enemies/detection.gd` detects sneaking players at half the normal range. When RPG-18 adds enemies, use the same range check and repeat the approach test in game.

**RPG-08** — Local parties of two, three, and four passed host-controlled start and movement checks on the test plane. A fifth connection was refused. Remaining players continued after a guest left. UPnP mapping and removal succeeded on the host router. Test an internet invite from a second network and repeat the spawn check in the courtyard once RPG-05 is ready.

**RPG-03** — Robert and Paul each cloned the repository and confirmed that the Godot prototype runs.

**RPG-06 and RPG-07** — Walking, sprinting, and shoulder-camera orbit are ready to try on the empty plane. Check wall collisions and camera clearance once the courtyard exists.

Add the task ID, what happened, and the next action. Link the GitHub issue if one exists.

[done]: docs/status/done.svg
