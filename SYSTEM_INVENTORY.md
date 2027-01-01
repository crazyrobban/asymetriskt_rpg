# Project system inventory

31 December 2026 · [Game on main at 8410ccf](https://github.com/crazyrobban/asymetriskt_rpg/tree/8410ccf6126c03088bd9d241c0d03fbf8196316a) · [Game Lab beta at 057bbb7](https://github.com/crazyrobban/asymetriskt_rpg/tree/057bbb76002e689bddfecbc48e9614675e17ec3e) · [Game Systems checklist](GAME_SYSTEMS.md) · [Session handover](SESSION_HANDOVER.md)

This first pass identifies 150 systems and capabilities across the game, experiments, editors and production tools. The headings help readers find related work. Several rows can describe one implementation, and a single feature can appear in several contexts. System boundaries and responsibilities remain open for discussion.

**Start with surfaces.** Erik can already make different footstep sounds on wood and in water. [Movement and perception](#movement-and-perception) also covers ideas for who can hear him. [World and environment](#world-and-environment) lists proposals for ice, traction and elemental reactions. [Animation, editors and Playtest](#animation-editors-and-playtest) includes an arena for testing those interactions. Each has a different state of development.

## Reading the evidence

- **Game** covers the main prototype, including mode-specific features, practice scenes and the original Combat Lab. **Beta** covers Combat Lab Beta and Game Lab on the separate branch. Some features work only in previews or selected trials. **Tools** covers existing production and testing resources.
- **Open** means an open task on main. **Checklist** covers planned work and experiments under discussion. **Idea** covers proposals, examples and reference material. Inclusion here makes no scheduling commitment.
- A dash means no corresponding entry was found in the reviewed sources. This is a static review of source files, guides, checklists, task records and both idea boards. It does not certify runtime behaviour or coverage of unpublished work.
- The [main task register](https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md) lists 104 tasks as Done, 30 In progress and 28 Open. All 162 appear below. A task may cover several rows. Main can still show work as In progress when the beta already contains it.
- Evidence links point to the reviewed snapshots. **Game** links to the main guide, **Guide** to Game Lab, **Plan** to its refinement checklist and **Lab beta** to the Combat Lab Beta guide. **RPG ideas** and **Lab ideas** link to the split idea boards on the beta branch. Line numbers identify the start of the relevant passage.

## Topics

| Topic | Existing only | Existing with proposals | Proposed only | Total |
| --- | ---: | ---: | ---: | ---: |
| [Players and progression](#players-and-progression) | 1 | 9 | 2 | 12 |
| [Movement and perception](#movement-and-perception) | 0 | 11 | 3 | 14 |
| [Equipment and economy](#equipment-and-economy) | 2 | 9 | 5 | 16 |
| [Attacks and defence](#attacks-and-defence) | 1 | 9 | 3 | 13 |
| [Magic, effects and conditions](#magic-effects-and-conditions) | 2 | 7 | 2 | 11 |
| [World and environment](#world-and-environment) | 3 | 9 | 3 | 15 |
| [NPCs, encounters and quests](#npcs-encounters-and-quests) | 5 | 3 | 2 | 10 |
| [Multiplayer and session state](#multiplayer-and-session-state) | 1 | 4 | 1 | 6 |
| [Interface, presentation and accessibility](#interface-presentation-and-accessibility) | 3 | 4 | 0 | 7 |
| [Game Lab data and calculations](#game-lab-data-and-calculations) | 3 | 14 | 2 | 19 |
| [Animation, editors and Playtest](#animation-editors-and-playtest) | 4 | 9 | 5 | 18 |
| [Production and verification](#production-and-verification) | 4 | 4 | 1 | 9 |
| **Total** | 29 | 92 | 29 | 150 |

## Players and progression

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Character slots and saves** | **Game** Four local slots, names, base classes, selection and legacy save defaults. | — | [Game L540][r540] · [slots.gd][file1] · [RPG-24][t24] |
| **Appearance and portraits** | **Game** Shared rig, gender, body proportions, face and hair presets, live preview and portraits. | **Idea** Appearance reflecting attributes. | [Game L545][r545] · [RPG ideas L11][i11] · [RPG-36][t36] · [RPG-40][t40] · [RPG-87][t87] · [RPG-100][t100] |
| **Class and subclass choice** | **Game** Warrior, Rogue and Mage. Permanent level 10 subclass choice changes title and portrait. One Warrior option remains locked. | **Idea** Class-specific equipment, base stats and perks. | [Game L101][r101] · [RPG ideas L16][i16] · [RPG-139][t139] |
| **Race and build templates** | **Beta** Character, race, class, subclass, stat set and equipment links for sample builds. | **Checklist** Broader character build and combat loadout views. | [Guide L110][g110] · [Plan L515][p515] |
| **Experience and level progression** | **Game** Lifetime XP, increasing thresholds, carryover and per-slot saves. Practice kills award XP once. | **Idea** Use-based advancement and alternative learning paths. | [Game L93][r93] · [RPG ideas L517][i517] · [RPG-34][t34] |
| **Perks and unlocking** | **Game** Mage Teleport Dodge can be unlocked through saved data. | **Open** Level and XP purchase tree with subclass perks.<br>**Checklist** Migrate beta perks to passive skills while preserving links and the parry reward. | [PERKS.md][file2] · [Plan L579][p579] · [RPG-35][t35] |
| **Fighter generation** | **Beta** Seeded templates, personality choice and weighted technique draws without replacement. Generated fighters share a preview rig. | **Idea** Broader NPC generation with faction, role and inventory. | [Guide L115][g115] · [Lab ideas L63][j63] |
| **Skill bar and loadouts** | **Game** Preview, assign, swap or clear two placeholder skills per character with cooldown and requirement displays. | **Checklist** Separate learned, granted, equipped and temporarily unavailable states. | [Game L47][r47] · [Plan L519][p519] · [RPG-110][t110] |
| **Skill acquisition and discovery** | — | **Idea** Trainers, exploration, combat discoveries, rare master techniques and use-based improvement. | [RPG ideas L517][i517] · [RPG ideas L537][i537] · [RPG ideas L343][i343] |
| **Passive skills and capacity** | — | **Checklist** Permanent and equippable passives, requirements, shared capacity, discounts and respec handling. | [Plan L543][p543] · [Plan L579][p579] |
| **Proficiency and weighted rewards** | **Beta** Per-character weapon scores, thresholds, weighted skill pools and weapon-specific overrides replace the beta rank approach. | **Checklist** Extend active skill selection, availability and proficiency rewards. | [Guide L63][g63] · [Plan L46][p46] · [RPG-140][t140] · [RPG-141][t141] · [RPG-142][t142] · [RPG-143][t143] |
| **Health, stamina and mana** | **Game** Separate player resources, stamina spending and recovery, mana channel costs and regeneration.<br>**Beta** Pool and regeneration previews. | **Idea** Exertion, exhaustion and recovery trade-offs. | [stamina.gd][file3] · [Game L79][r79] · [Guide L354][g354] · [RPG ideas L160][i160] · [RPG-38][t38] |

[Back to topics](#topics)

## Movement and perception

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Locomotion and posture** | **Game** Camera-relative movement, acceleration, upright slow walk, sprint, sneak and motion transitions. | **Idea** Distinct exploration and combat movement, momentum, braking and pivots. | [player.gd][file4] · [Game L39][r39] · [RPG ideas L408][i408] · [RPG ideas L421][i421] · [RPG-06][t6] · [RPG-15][t15] · [RPG-105][t105] |
| **Camera and clearance** | **Game** Over-the-shoulder orbit, obstruction handling and cave clearance. | **Idea** Camera-led, travel-led and hybrid steering profiles. | [camera_arm.gd][file5] · [camera_clearance.gd][file6] · [Lab ideas L374][j374] · [RPG-07][t7] · [RPG-115][t115] |
| **Target locking and facing** | **Game** Select, cycle, circle, release and recover after target death or distance changes. | **Idea** Limits on turning with a target and free look. | [Game L117][r117] · [RPG ideas L439][i439] · [RPG-81][t81] · [RPG-82][t82] |
| **Dodge techniques** | **Game** Warrior hop, Rogue roll, Mage sidestep or unlocked blink with stamina cost and obstacle checks. | **Idea** Learnable evasions, guard steps and equipment requirements. | [Game L123][r123] · [RPG ideas L503][i503] · [RPG-39][t39] |
| **Jumping, landing and falls** | **Game** Grounded Rogue jump, airborne sneak transition and sandbox edge reset. | **Idea** Running jumps, vaults, landing recovery, falls and attacks in the air. | [Game L43][r43] · [RPG ideas L632][i632] · [RPG-27][t27] |
| **Load and mobility** | **Beta** Weight, armour restriction and carry capacity can be represented. Main armour tiers do not change speed. | **Idea** Separate pack load from limb and torso mobility, technique thresholds and movement penalties. | [Game L595][r595] · [Guide L41][g41] · [RPG ideas L447][i447] · [RPG ideas L727][i727] |
| **Terrain traversal and traction** | **Game** Terrain, slopes, roads and bridges can be traversed. | **Idea** Grip, slope direction, wet footing, slipping and equipment-dependent braking. | [terrain.gd][file7] · [RPG ideas L580][i580] · [Lab ideas L398][j398] |
| **Swimming, diving and climbing** | — | **Idea** Buoyancy, breath, heavy kit, grip, climbing stamina and alternate paths through ruins. | [RPG ideas L696][i696] · [RPG ideas L760][i760] · [RPG ideas L794][i794] |
| **Body contact and pushing** | **Game** Solid obstacles constrain travel and dashes. | **Idea** Situational teammate contact, bracing, tackles, secondary impacts and holding doorways. | [player.gd][file4] · [RPG ideas L1030][i1030] · [Lab ideas L491][j491] |
| **Movement assistance** | — | **Idea** Foot placement on stairs, obstacle negotiation, edge protection, buffered input and late jumps. | [RPG ideas L1072][i1072] · [Lab ideas L512][j512] |
| **Stealth and concealment** | **Game** Sneaking changes pace, pose, sound and detection range. | **Idea** Upright stealth, cover, lighting, armour noise and trained techniques. | [Game L43][r43] · [detection.gd][file8] · [RPG ideas L824][i824] · [RPG-28][t28] |
| **Footsteps and surfaces** | **Game** Foot contacts select surface audio by pace, including recorded wood and water sounds. | **Idea** Foot, surface and armour sound contributions with independent gameplay audibility. | [footsteps.gd][file9] · [RPG ideas L844][i844] · [RPG-78][t78] · [RPG-80][t80] |
| **Noise propagation** | — | **Idea** Surface sound, ambient masking, rain, doors, impact distractions and hearing distance independent of audio playback. | [RPG ideas L844][i844] · [Lab ideas L469][j469] |
| **Perception and investigation** | **Game** Enemy detection and pursuit.<br>**Beta** NPC detection ranges and behaviour history. | **Idea** Hearing, field of view, occlusion, suspicion, investigation, last known position and search. | [detection.gd][file8] · [Lab beta L69][c69] · [Lab ideas L469][j469] · [RPG-18][t18] |

[Back to topics](#topics)

## Equipment and economy

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Backpack and equipment** | **Game** Per-character grid, equip slots, drag and drop, tooltips, hand conflicts, saved layout, pouches and proximity pickup. | — | [Game L562][r562] · [gear.gd][file10] · [RPG-14][t14] |
| **Individual item identity** | **Game** Gear and personal drops persist in supported modes. Valley gear changes are temporary. | **Checklist** Distinct instance and definition IDs, ownership, trading, transfer and reconnect across clients. | [Game L571][r571] · [Game L259][r259] · [Plan L269][p269] |
| **Weapons and damage data** | **Game** Swords, axes, great weapons, daggers, mace, staff, dual wield and unarmed attacks. Inventory displays slash, pierce and blunt components.<br>**Beta** Weapon type inheritance, grips, methods and custom profiles. | — | [Game L573][r573] · [Guide L43][g43] · [RPG-56][t56] · [RPG-57][t57] · [RPG-58][t58] · [RPG-59][t59] · [RPG-61][t61] · [RPG-62][t62] · [RPG-63][t63] · [RPG-88][t88] · [RPG-104][t104] |
| **Equipment requirements** | **Game** Equipment slot restrictions, shield combinations and the off-hand torch trade-off.<br>**Beta** Design fields for level, Strength and handling. | **Idea** Class restrictions and learned mobility requirements. | [Game L195][r195] · [Guide L41][g41] · [RPG ideas L37][i37] · [RPG ideas L493][i493] |
| **Body armour and clothing** | **Game** Wearable sets, robes, cosmetic hood and cape, slot restrictions, combined protection and fitted visuals. | **Open** Armour wearing remains open despite prototype coverage.<br>**Checklist** Hit location and damage-specific protection. | [Game L589][r589] · [Plan L77][p77] · [RPG-16][t16] · [RPG-101][t101] · [RPG-106][t106] · [RPG-108][t108] |
| **Shields and item wear** | **Game** Round and heater shields, guard reduction, per-item durability, wear and persistence. | **Checklist** Checklist proposes retiring wear and repair in favour of character structural damage. | [Game L623][r623] · [Plan L99][p99] · [RPG-60][t60] · [RPG-102][t102] · [RPG-104][t104] |
| **Equipment materials** | **Beta** Armour piece, type and material links with inherited properties, grants and resistance previews. | **Checklist** Material protection factors, Mithril weapons and local exceptions. | [Guide L23][g23] · [armour.gd][file11] · [Plan L77][p77] · [Plan L47][p47] · [RPG-144][t144] |
| **Protection by body part** | **Beta** Armour protection and per-type previews. | **Checklist** Resolve mixed damage against the struck location and compare padding.<br>**Idea** Layered armour mobility tests. | [Guide L41][g41] · [Plan L654][p654] · [Plan L661][p661] · [Lab ideas L296][j296] |
| **Penetration and shared armour reduction** | — | **Checklist** Attack-specific penetration, body-part armour reduction for allies and fixed versus percentage calculations. | [Plan L717][p717] · [Plan L737][p737] |
| **Sharpness and equipment traits** | — | **Checklist** Sharpenable, Concussive and Armour Piercing parameters, loss on qualifying hits and modifiers to existing traits. | [Plan L676][p676] · [Plan L943][p943] · [Plan L1154][p1154] |
| **Runes, crafting and enchantments** | — | **Idea** Runesmith class or craft, enduring individual inscriptions, base priority, curse protection and reactions.<br>**Checklist** Track individual enchantments through item transfers. | [RPG ideas L22][i22] · [Lab ideas L150][j150] · [Plan L269][p269] |
| **Consumables and ammunition** | **Beta** Consumable definitions and supported Playtest use.<br>**Game** Tavern drinks and enemy projectile attacks. | **Checklist** Reusable ammunition types, ingredients and quest item categories. | [bridge.gd][file12] · [Game L239][r239] · [Plan L1590][p1590] |
| **Loot containers and rewards** | **Game** Animated chest preview and boss chest prop. Some loot chances are listed in the bestiary. | **Open** Exclusive access, remaining contents, shared pickup and container removal. | [Game L638][r638] · [BEASTIARY.md][file13] · [RPG-64][t64] · [RPG-65][t65] |
| **Currencies and merchants** | **Game** The tavern has a world-local copper purse and party purchases. Shopkeepers are present. | **Checklist** Shared currencies, item values, rarity, merchant offers and price adjustments.<br>**Open** Sanctuary trading and services. | [Game L243][r243] · [Plan L108][p108] · [Plan L153][p153] · [RPG-94][t94] |
| **Crafting and social statistics** | — | **Idea** Crafting speed, bargaining and faction reputation appear as example stats. A full crafting or faction simulation is unspecified. | [Lab ideas L111][j111] |
| **Lockpicking, theft and traps** | — | **Open** Door and chest locks, pickpocket transfers and permanent trap disarming for both players. | [Plan L863][p863] · [RPG-19][t19] · [RPG-20][t20] · [RPG-21][t21] |

[Back to topics](#topics)

## Attacks and defence

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Attack input and contact** | **Game** Camera-aimed punches, directional strikes, movement lock, contact, misses and class or weapon cooldowns. | **Checklist** Reach, contact quality, handling and mixed damage trials. | [Game L431][r431] · [melee.gd][file14] · [Plan L292][p292] · [Plan L650][p650] · [RPG-25][t25] · [RPG-66][t66] |
| **Weapon stances and grips** | **Game** Draw, sheathe, stowed placement, hand and shield clearance, ready poses and weapon-specific animation sets. | — | [Game L303][r303] · [grip_solver.gd][file15] · [RPG-41][t41] · [RPG-44][t44] · [RPG-45][t45] · [RPG-46][t46] · [RPG-47][t47] · [RPG-48][t48] · [RPG-49][t49] · [RPG-50][t50] · [RPG-51][t51] · [RPG-52][t52] · [RPG-53][t53] · [RPG-79][t79] · [RPG-83][t83] · [RPG-85][t85] · [RPG-98][t98] |
| **Block and damage reduction** | **Game** Armour absorbs first, then ordinary or shield block reduces remaining damage. | **Checklist** Compare block before armour, transferred force, penetration, guard arc and stamina loss. | [Game L634][r634] · [Plan L451][p451] · [Plan L484][p484] · [RPG-26][t26] |
| **Parry and guard break** | **Game** Combat Lab parry study and sparring.<br>**Beta** Timed reactions and parry rewards in supported trials. | **Checklist** Configurable defence skills, parry windows and guard break reactions. | [parry_lab.gd][file16] · [Lab beta L13][c13] · [Plan L437][p437] · [Plan L507][p507] · [RPG ideas L189][i189] |
| **Melee openings and finishers** | **Game** Sweep knocks prone, low stab causes Bleed, mace removes helmet, dagger Trauma accumulates a party damage threshold. | **Checklist** General Exposed openings, eligibility, consumption, critical follow-ups and team credit. | [Game L285][r285] · [Game L293][r293] · [Plan L599][p599] · [RPG-69][t69] · [RPG-70][t70] · [RPG-71][t71] · [RPG-75][t75] · [RPG-77][t77] |
| **Ranged combat** | **Game** Crossbow Imp and bandit archer attacks in practice. | **Open** Player bows and crossbows with aiming, projectiles and solid impact checks. | [Game L482][r482] · [Game L518][r518] · [RPG-29][t29] |
| **Impact and interruption** | **Game** Hit reactions, recoil and knockdowns in specific fights.<br>**Beta** Axe impact tuning. | **Checklist** Per-hit force, resistance, angle, action commitment, interruption and stagger windows. | [reaction.gd][file17] · [Lab beta L120][c120] · [Plan L315][p315] · [Plan L356][p356] |
| **Pushback and displacement** | **Game** Specific hit and death impulses.<br>**Beta** Combat movement experiments. | **Checklist** Push distance, resistance, obstacles and secondary impacts independently of stagger. | [Game L478][r478] · [Plan L389][p389] · [Lab ideas L491][j491] |
| **Structural damage and recovery** | — | **Checklist** Persistent character instability, recovery, susceptibility to knockdown and guard failure.<br>**Idea** Hidden enemy strain and temporary imbalance. | [Plan L99][p99] · [RPG ideas L206][i206] |
| **Action permissions and cancels** | **Game** Specific attack, dodge and channel locks. Combat Lab tests cancellation presets. | **Checklist** Per-control restrictions, maximum lockout, recovery, immunity and repeated control checks.<br>**Idea** Voluntary and forced interruption priority. | [player.gd][file4] · [Combat Lab L72][l72] · [Plan L1047][p1047] · [RPG ideas L966][i966] |
| **Attack assistance and commitment** | — | **Idea** Per-phase aim correction, shield alignment, evasive steering, positioning and recovery after forced interruptions. | [RPG ideas L1122][i1122] · [RPG ideas L966][i966] |
| **Skill application rules** | — | **Checklist** Contact, transmitted force, minimum damage, guard state, damage tags, charge consumption and conditional chance rolls. | [Plan L492][p492] |
| **Cooperative combat and combos** | **Game** Shared raider openings and damage in practice.<br>**Beta** Combo inspection and follow-up editing. | **Checklist** Team openings, critical hit coordination, subclass combinations and activation rules. | [Game L297][r297] · [Lab beta L132][c132] · [Plan L599][p599] · [Plan L584][p584] |

[Back to topics](#topics)

## Magic, effects and conditions

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Spell book and channeling** | **Game** Mage spell selection, targeting, resource drain, concentration and interruption. | — | [Game L69][r69] · [SPELL_BOOK.md][file18] · [RPG-110][t110] |
| **Dimension Door** | **Game** Paired placement and player transport in supported scenes, including co-op. | **Idea** Broader transport of objects is described in the spell concept. | [Game L69][r69] · [SPELL_BOOK.md][file18] · [RPG-111][t111] |
| **Stasis** | **Game** Mage maintains a freeze on eligible targets. Pose and attack resume on release. | — | [Game L83][r83] · [stasis.gd][file19] · [RPG-161][t161] |
| **Named ailments** | **Game** Bleed, Trauma and Stasis have specific combat handling. | **Idea** The status list also describes Rage, Poisoned, Slow bleed and Enflamed. | [status.md][file20] · [melee_enemy.gd][file21] · [Game L293][r293] |
| **Timed combat effects** | **Beta** Some self buffs, periodic damage, movement and attack changes run in Playtest. Enemy effects have a single-opponent scope. | **Checklist** Per-target state, independent lifetimes and overlapping area tests. | [Guide L354][g354] · [character_stats.gd][file22] · [Plan L850][p850] · [Plan L866][p866] |
| **Triggers and effect results** | **Beta** Event links, chance, conditions and timed or periodic effects in supported trials. | **Checklist** Step 13 adds event compatibility, multiple results and chained effects. | [character_stats.gd][file22] · [Guide L354][g354] · [Plan L841][p841] |
| **Status instances and stacking** | **Beta** Timers and repeat rules for effects in a single-opponent context. | **Checklist** Step 14 covers independent targets, six repeat behaviours, overflow, durations and stack strength. | [Guide L354][g354] · [Plan L1005][p1005] · [Plan L1037][p1037] |
| **Status interactions and removal** | — | **Checklist** Application, consumption, cleansing, transformation, immunities, buildup, lifecycle cues and source-dependent removal. | [Plan L853][p853] · [Plan L1037][p1037] |
| **Control recovery** | — | **Checklist** Absolute release timers, early removal, diminishing returns, immunity and independent control of movement, attacks, defence and item use. | [Plan L1047][p1047] · [Plan L1063][p1063] |
| **Condition evaluation** | **Beta** Nested All, Any and None, property comparisons, source and target context, timing, preview and reusable condition editing. | **Checklist** Status, hit location, action phase, environment and event context checks. | [Guide L200][g200] · [Guide L226][g226] · [Plan L845][p845] · [RPG-157][t157] |
| **Tags and matching** | **Beta** Shared flat classifications, targeting and tag checks. | **Idea** Hierarchical tags with parent matches. | [Guide L220][g220] · [Lab ideas L95][j95] |

[Back to topics](#topics)

## World and environment

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Sandbox and quest courtyard** | **Game** Solo gridded test level with edge recovery and a co-op practice scene. | **Open** Two-spawn medieval courtyard with gate, stairs and walls. | [Game L7][r7] · [test_level.gd][file23] · [RPG-03][t3] · [RPG-05][t5] |
| **Seeded landscape generation** | **Game** Explore Valley, roads, bridges, villages, fields, forests, mountains and replayable seeds. | — | [Game L251][r251] · [valley_layout.gd][file24] · [RPG-68][t68] |
| **Connected zones and biomes** | **Game** North Road has ten connected areas, fixed identities and junctions with seeded local terrain and landmarks. | **Idea** Revisit variation and starting in the last safe zone. | [Game L164][r164] · [RPG ideas L390][i390] · [RPG-89][t89] · [RPG-90][t90] · [RPG-99][t99] |
| **Route map, signs and discovery** | **Game** Map, routes, forks, wayfinding and cave marker. | **Open** Discovery-aware world map, known destinations, safety and encounter visibility. | [Game L172][r172] · [route_map.gd][file25] · [RPG-95][t95] |
| **Streaming and world travel** | **Game** North Road keeps all ten areas loaded. The tavern prepares its interior in advance. | **Open** Load neighbours, unload distant areas and restore changes on revisits. | [Game L187][r187] · [Game L237][r237] · [RPG-91][t91] · [RPG-125][t125] |
| **Caves and lighting** | **Game** Seeded connected Thornwood chambers, continuous entry, darkness, off-hand torch and camera constraints. No cave encounter or loot in this prototype. | — | [Game L195][r195] · [RPG-113][t113] · [RPG-115][t115] |
| **Ground, water and vegetation rendering** | **Game** Terrain shading, water reflections, wind, grass response, airborne particles and tracks. | — | [Game L189][r189] · [Game L257][r257] · [environment.md][file26] · [RPG-72][t72] · [RPG-73][t73] · [RPG-112][t112] |
| **Weather and climate** | **Game** Scene-specific wind and visual weather cues. | **Open** Synchronised random transitions between clear, cloudy and rainy weather.<br>**Checklist** Weather interacting with surfaces and statuses. | [Game L155][r155] · [Plan L873][p873] · [RPG-74][t74] |
| **Surface types and properties** | **Game** Per-surface footstep playback. | **Checklist** Reusable water, ice, mud, oil, grass and stone with friction, movement, traits, effects and feedback. | [footsteps.gd][file9] · [Plan L861][p861] |
| **Area occupancy and propagation** | — | **Checklist** Region boundaries, entry and exit, connected water, affected occupants, periodic pulses and prevention of duplicate hits. | [Plan L866][p866] |
| **Elemental transformations** | — | **Checklist** Rain, freezing, melting, steam, conduction, oil and poison ignition, wind-driven fire and ice breaking under impact. | [Plan L873][p873] |
| **Environmental hazards and credit** | — | **Checklist** Electrified pool, stun rolls, friendly fire, setup and displacement credit, propagation limits and shared outcomes. | [Plan L866][p866] · [Plan L885][p885] |
| **Interactive and breakable scenery** | **Game** Doors, chairs, bar items and personal drops have specific interactions. | **Checklist** Flammable doors, conductive fences, frozen locks, breakable objects and cursed chests. | [Game L235][r235] · [Plan L873][p873] |
| **World encounters and points of interest** | **Game** Scenery and reserved camps exist. The road guide identifies unpopulated camps. | **Open** Seeded sites, patrols, pursuit, return, cleared camps and named minibosses. | [Game L191][r191] · [RPG-92][t92] · [RPG-93][t93] · [RPG-109][t109] |
| **Sanctuaries and checkpoints** | **Game** Highhaven, Ashwick and Dunmourn have arrival choices, residents and activities. | **Open** Safe pursuit boundaries, trade, repair, rest, checkpoint discovery and respawn. | [Game L207][r207] · [RPG-94][t94] · [RPG-118][t118] |

[Back to topics](#topics)

## NPCs, encounters and quests

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Resident routines and settlements** | **Game** Town jobs, routes, greetings, street sounds, market stalls, forge, care and procession scenes. | — | [Game L207][r207] · [havens guide][file27] · [RPG-116][t116] · [RPG-118][t118] |
| **Tavern and shared interaction** | **Game** The Amber Hart supports seating, bartender orders, individual mugs, party rounds, drinking and a shared visit. | — | [Game L231][r231] · [tavern guide][file28] · [RPG-117][t117] · [RPG-125][t125] |
| **Conversation and voting** | **Game** A specific bar interaction exists. | **Open** General NPC conversations, nearby participation, votes, initiator choices and shared quest acceptance. | [Game L239][r239] · [RPG-17][t17] · [RPG-103][t103] |
| **Quest objectives and shared pickups** | — | **Open** Gatekeeper, missing key, once-only collection, gate unlock, common objective and two-computer verification. | [RPG-10][t10] · [RPG-11][t11] · [RPG-12][t12] |
| **Raider and combat practice** | **Game** Detection, pursuit, attack, health, reset and armour state. Shared practice raider in co-op. | — | [Game L269][r269] · [Game L291][r291] · [practice.gd][file29] · [RPG-18][t18] · [RPG-77][t77] |
| **Demon Imp and warband** | **Game** Melee guarding, dodging, ranged bolts, shaman healing and resurrection, weapon recovery and armoured axeman. Solo practice. | — | [Game L468][r468] · [Game L482][r482] · [imp guide][file30] · [RPG-55][t55] · [RPG-114][t114] · [RPG-136][t136] |
| **Boss encounters** | **Game** Cinder Trial has a hand-placed boss, awakening, gaze, telegraphed attacks, counter windows, retry and chest prop. | **Open** Random named world minibosses remain separate. | [Game L496][r496] · [BEASTIARY.md][file13] · [RPG-155][t155] · [RPG-159][t159] · [RPG-109][t109] |
| **Blackpine Pass and enemy roster** | **Game** Goblin, wolf, bandit, archer and giant rat inspection, duel and rounds in Combat Practice. These appearances do not establish road patrols. | — | [Game L518][r518] · [BEASTIARY.md][file13] · [RPG-160][t160] |
| **NPC decision profiles** | **Beta** Selected NPC settings, knight behaviour and monitoring. | **Checklist** Shared behaviour profiles, personality, skill usage and item-specific preferences. | [Lab beta L55][c55] · [Guide L350][g350] · [Plan L1407][p1407] |
| **Choice scoring and commitment** | — | **Checklist** Eligibility, utility scoring, randomness, target switching, perception delays, reaction time and commitment.<br>**Idea** Adaptation to the player's style and enemy coordination. | [Plan L1461][p1461] · [Plan L1522][p1522] · [RPG ideas L376][i376] |

[Back to topics](#topics)

## Multiplayer and session state

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Hosting and joining** | **Game** Two to four players, invite codes, UPnP, host admission and lobby roster. Lobby-only joining. | **Open** Public server directory and player counts. | [Game L646][r646] · [lobby.gd][file31] · [RPG-04][t4] · [RPG-08][t8] · [RPG-23][t23] |
| **Movement and remote players** | **Game** Independent controls and cameras, replicated movement, poses and visible gear. Movement task still marked open. | **Idea** Prediction, correction, action timing and comparison under latency. | [Game L652][r652] · [companion.gd][file32] · [RPG ideas L1149][i1149] · [RPG-09][t9] |
| **Loading and party awareness** | **Game** Party readiness, individual loading progress, activity, direction, distance, health and nameplates. | — | [Game L653][r653] · [party_hud.gd][file33] · [RPG-129][t129] |
| **Host migration** | **Game** Backup selection, host quit or crash, reconnect and recovery of supported practice and tavern state. | **Idea** Mid-action transfer with ongoing effects and displacement. | [Game L665][r665] · [Lab ideas L564][j564] · [RPG-22][t22] |
| **Shared world persistence** | **Game** Selected co-op destinations and practice state synchronise. | **Open** Host seed, zone changes, discoveries, enemies, loot and quests across independent travel, backtracking and late joins. | [Game L652][r652] · [RPG-96][t96] |
| **Party communication** | — | **Open** Once-only party text delivery to every connected player. | [RPG-32][t32] |

[Back to topics](#topics)

## Interface, presentation and accessibility

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Menus, input and game state** | **Game** Main menu, character selection, controls, pause and resume, escape handling, focus and mouse capture. | — | [Game L9][r9] · [Game L45][r45] · [controls.gd][file34] · [RPG-37][t37] · [RPG-42][t42] · [RPG-76][t76] |
| **Character pages and HUD** | **Game** Character, inventory, skills, spell book, hotbar, resource display, cooldowns, party information and compact HUD. | — | [Game L47][r47] · [Game L61][r61] · [RPG-33][t33] · [RPG-110][t110] |
| **Display and rendering settings** | **Game** Display modes, resolution preview and revert, driver choice, frame cap, VSync, FSR, shadows, bloom and sharpening. | **Open** Extend resolution options, aspect ratios and fallback tests. | [Game L138][r138] · [RPG-30][t30] · [RPG-31][t31] · [RPG-119][t119] · [RPG-120][t120] · [RPG-122][t122] · [RPG-153][t153] |
| **Effects and comfort controls** | **Game** Local gore, grass and particle preferences. Gameplay damage still applies with gore hidden. | **Open** Player-specific camera shake preference. | [Game L154][r154] · [RPG-123][t123] |
| **Sound and music** | **Game** Music and effects sliders, footsteps, swing, armour impact and blade draw sounds, towns and tavern ambience. | **Open** Master volume and combined mute and persistence checks. | [Game L156][r156] · [Game L444][r444] · [RPG-67][t67] · [RPG-84][t84] · [RPG-121][t121] |
| **Character motion and clothing** | **Game** Locomotion poses, facial and hair detail, fitted armour, equipment mounting, cloth deformation and cloak clearance. | **Idea** Pose blending, foot contact and slip analysis across actions. | [Game L615][r615] · [locomotion.gd][file35] · [Lab ideas L358][j358] · [RPG-43][t43] · [RPG-85][t85] · [RPG-86][t86] · [RPG-87][t87] · [RPG-100][t100] · [RPG-108][t108] |
| **Wounds, death and feedback** | **Game** Impact cues, weapon blood, wounds, jugular cuts, decals, dismemberment, imp ragdolls and recovery. | — | [Game L448][r448] · [wounds.gd][file36] · [imp guide][file30] · [RPG-54][t54] · [RPG-107][t107] · [RPG-77][t77] |

[Back to topics](#topics)

## Game Lab data and calculations

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Game Data workspace** | **Beta** Definition browsing, weapon and armour creation, character inspection and links to Actions, Combos and Playtest. | **Checklist** Phase 4 proposes a unified property editor, overview, filters and creation workflows. | [Guide L13][g13] · [Plan L49][p49] · [Plan L1582][p1582] · [RPG-135][t135] · [RPG-137][t137] |
| **Definitions and properties** | **Beta** Kinds, typed properties, defaults, units, validation and record migrations. Empty categories can still be authored. | **Checklist** Mandatory, suggested, conditional and optional properties.<br>**Idea** Custom resource categories. | [Guide L378][g378] · [Plan L1210][p1210] · [Lab ideas L73][j73] · [RPG-147][t147] |
| **Project library and identity** | **Beta** Stable UUIDs, per-definition Godot resources, references and shared project reload. The baseline has 112 definitions. | **Checklist** Broader instance tracking and impact searches. | [Guide L17][g17] · [Guide L284][g284] · [Plan L231][p231] · [RPG-145][t145] · [RPG-146][t146] · [RPG-148][t148] |
| **Inheritance and overrides** | **Beta** Individual inherited entries, sources, disabled grants, selective inheritance and local changes. | **Checklist** Complete the overview and selective reset controls. | [inheritance.gd][file37] · [Plan L1125][p1125] · [RPG-149][t149] · [RPG-150][t150] |
| **Local and reusable entries** | **Beta** Shared links, inline definitions, promotion, detachment, reuse and overrides in supported editors. | **Checklist** Expand consistent editing and unique skill visibility. | [Guide L385][g385] · [Plan L1184][p1184] · [Plan L1204][p1204] · [RPG-151][t151] |
| **Draft changes and recovery** | **Beta** Save one or all, undo, redo, discard, private backups, migration and restoration. | — | [Guide L323][g323] · [Guide L331][g331] · [RPG-145][t145] · [RPG-146][t146] |
| **Review and publication** | **Beta** Field confirmation, dependencies, change impact, batch publication, unpublishing and restoring a saved definition. | **Idea** Publication history and automatic replacement suggestions. | [Guide L299][g299] · [Guide L313][g313] · [Lab ideas L23][j23] · [Lab ideas L29][j29] · [RPG-152][t152] |
| **Reminders and prerequisites** | **Beta** Shared flags, missing typed references, matching suggestions and publication blockers. | **Idea** Designer profiles, attribution and private reminders. | [Guide L186][g186] · [Lab ideas L11][j11] |
| **Game integration** | **Beta** Gameplay reads published damage and timing for the bound great axe and selected combat, XP, chase and detection settings for Raiders and Imps. The checked-in individual publication set is empty. Broad Game Lab stats and effects remain preview-specific. | — | [Guide L198][g198] · [Guide L348][g348] · [game_rules.gd][file38] · [RPG-135][t135] |
| **Stat ownership and grants** | **Beta** Register fields, assign shared stats, set universal, optional, granted or incompatible modes, resolve source and local values. | — | [Guide L118][g118] · [stat_owners.gd][file39] · [RPG-154][t154] |
| **Modification permissions** | **Beta** Shared Modifiable switch. A locked stat ignores attempts but an attached modifier can block publication. | **Checklist** Automatic, Allowed and Locked with inactive reasons, reset and publication audit. | [Guide L144][g144] · [Plan L29][p29] |
| **Modifier targeting and scope** | **Beta** Character, weapon, armour, skill and effect targets. Select specific entries, slots, tags, exclusions, source and activation. | **Checklist** Extend relevant numerical targets and inventory contexts.<br>**Idea** Behaviour overrides for non-numerical choices. | [Guide L162][g162] · [Guide L196][g196] · [Lab ideas L120][j120] · [RPG-156][t156] |
| **Trait authoring and parameters** | **Beta** Reusable traits and grants. | **Checklist** Step 15 exposes selected parameters per use with inheritance and reset. | [Guide L47][g47] · [Plan L932][p932] |
| **Stat resolution and precision** | **Beta** Base replacement, flat points, summed percentages, multipliers, fixed values, final points, rounding and bounds. | **Checklist** Team review of override precedence and priority. | [Guide L242][g242] · [Plan L1642][p1642] · [RPG-158][t158] |
| **Dependencies and inspection** | **Beta** Derived values, base, persistent and effective reads, cycle checks, contribution traces, tooltip previews and comparisons. | **Idea** Reactions to changes, suppression and replacement attempts. | [Guide L232][g232] · [Lab ideas L132][j132] |
| **Formula engine** | **Beta** Fourteen templates, visual and text editing, linked formulas, one dynamic input, named parameters, calibration, explanations and graph comparisons. | **Checklist** Review the template set after gameplay systems mature. | [Guide L255][g255] · [Plan L1642][p1642] · [RPG-162][t162] |
| **Stacking groups** | — | **Checklist** Step 12B covers automatic or manual matching, exclusions, one primary group, contribution selection, combination and caps.<br>**Idea** Simultaneous membership in several groups. | [Plan L773][p773] · [Lab ideas L126][j126] |
| **Duplicate grant handling** | **Beta** Shared effects can fire once per event while separate modifier grants stack. | **Checklist** Compare learned and granted copies, per-source credit, suppression, removal and re-equipping. | [Guide L113][g113] · [Plan L1140][p1140] |
| **Reusable calculation profiles** | — | **Checklist** Step 12C covers reusable calculations for groups. Broader proposals include benefit-specific curves, limits and diminishing returns. | [Plan L27][p27] · [Plan L796][p796] |

[Back to topics](#topics)

## Animation, editors and Playtest

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Original Combat Lab** | **Game** Standalone great axe workbench, grip changes, movement studies, hit and miss branches, knight sparring, guard and cancellation experiments. | — | [Combat Lab L7][l7] · [Combat Lab L32][l32] · [Combat Lab L72][l72] · [Combat Lab L167][l167] · [RPG-97][t97] |
| **Great axe transition studies** | **Game** Dedicated playback and prototype attacks, grip transfers, follow-ups, leap, bash and hit or miss recovery comparisons. | **Checklist** Original lab checklist tracks unfinished transitions and gameplay integration. | [Combat Lab L97][l97] · [Combat Lab L176][l176] · [greataxe_checklist.md][file40] |
| **Action editing and playback** | **Beta** Action sections, hit and cancel windows, timeline scrubbing, playback, restoration and attack comparison. | **Checklist** Phase-specific movement, turning and collision tracks. | [Lab beta L167][c167] · [Guide L102][g102] · [Plan L289][p289] · [RPG-124][t124] |
| **Animation library and movesets** | **Beta** Great axe clips, variations, assignment, movesets and local or shared editing scope. | **Checklist** Animation tab, wider clip sets, transitions and navigation between editors. | [Guide L75][g75] · [Plan L1349][p1349] · [RPG-138][t138] |
| **Chains and pose comparison** | **Beta** Compare poses and trails, follow-ups and draft timings for the existing three-hit chain. | **Checklist** General Chain Builder, requirements and benefits for custom sequences. | [Lab beta L132][c132] · [Guide L353][g353] · [Plan L1355][p1355] · [RPG-126][t126] |
| **Combat configuration** | **Beta** Saved tuning, attack damage, balance, weapon handling, stamina, NPC settings and loadable examples. | — | [Lab beta L91][c91] · [Lab beta L105][c105] · [Lab beta L120][c120] · [RPG-127][t127] · [RPG-128][t128] · [RPG-130][t130] |
| **Training and sparring** | **Beta** Dummy drills, live resource settings, orbit and gameplay views, adjustable knight and sparring rules. | — | [Lab beta L13][c13] · [Lab beta L33][c33] · [RPG-131][t131] · [RPG-133][t133] |
| **NPC testing and diagnostics** | **Beta** Raider and Imp logic, civilian routines, behaviour monitor, simulation-time event history and range overlays. | **Checklist** Wider AI editor, score inspection and scenario previews. | [Lab beta L55][c55] · [Plan L1455][p1455] · [Plan L1570][p1570] · [RPG-132][t132] |
| **Encounter editor** | **Beta** Up to eight enemies, placement, formations, target selection, per-enemy monitoring and separate group controls. | — | [Lab beta L81][c81] · [Guide L354][g354] · [RPG-134][t134] |
| **Game Lab combat simulation** | **Beta** Health, stamina, supported axe inputs, selected timed changes, single-opponent damage ticks and limited stagger. | **Checklist** Apply and remove statuses, temporary overrides, combat event replay and return to the same draft. | [Guide L350][g350] · [Plan L65][p65] |
| **Scenario comparison** | — | **Checklist** Inspect attack start, contact and costs. Compare repeatable cases side by side.<br>**Idea** Hold actor and inputs fixed while comparing runs. | [Plan L69][p69] · [Lab ideas L274][j274] |
| **Environment and arena editor** | — | **Idea** Reusable arenas, grids, spawns, terrain, obstacles, light, cover, weather and ambient noise in each test mode. | [Lab ideas L260][j260] |
| **Movement editor and monitor** | — | **Idea** Profiles, animation transitions, acceleration, load, traction and contact overlays. Trials include slopes, jumps, stealth, doorways and collisions. | [Lab ideas L352][j352] · [Lab ideas L368][j368] · [Lab ideas L566][j566] |
| **Network simulation** | — | **Idea** Latency, jitter, packet loss, disconnects, host transfer and pose or hit comparisons on the same inputs. | [Lab ideas L536][j536] |
| **Model library and attachments** | — | **Checklist** Shared model IDs, placeholders, equipment compatibility, inherited attachment points and per-item adjustments. | [Plan L1301][p1301] · [Plan L1320][p1320] |
| **Authoring navigation and consistency** | **Beta** Category and property views with dedicated creation flows. | **Checklist** Review shared interfaces, search, filters, prerequisites, default confirmation and impact previews.<br>**Idea** Nested editors and generated character templates. | [Guide L13][g13] · [Plan L49][p49] · [Plan L1617][p1617] · [Lab ideas L63][j63] · [Lab ideas L67][j67] |
| **Visibility and search** | **Beta** Category search, filters, references and impact review. | **Checklist** Unique skills, affected users, general property filters and change history. | [Guide L284][g284] · [Plan L1204][p1204] · [Plan L1293][p1293] · [Plan L1623][p1623] |
| **Content collaboration** | **Beta** Shared project resources and Git-based review. | **Checklist** Explore storage and team editing options.<br>**Idea** User attribution and review history. | [Guide L290][g290] · [Plan L237][p237] · [Lab ideas L11][j11] |

[Back to topics](#topics)

## Production and verification

| System or capability | Available in the reviewed version | Proposed or outstanding | Evidence |
| --- | --- | --- | --- |
| **Asset sources and credits** | **Tools** Avatar source and licensing notes, landscape and menu credits, inventory art prompts and footstep source documentation. | — | [CC0.md][file41] · [world credits][file42] · [menu credits][file43] · [prompts.md][file44] · [footsteps guide][file45] |
| **Project setup** | **Tools** Godot 4.8 project, asset import, menu entry scene and Git workflow. | — | [Game L5][r5] · [Game L673][r673] · [AGENTS.md][file46] · [RPG-01][t1] · [RPG-02][t2] · [RPG-03][t3] |
| **Build and distribution** | — | **Open** Scripted Linux and Windows exports. The documented workflow remains prospective. | [Game L791][r791] · [RPG-13][t13] |
| **Character and armour production** | **Tools** Avatar source preparation, body and hair variants, fitted garments, armour preview, icons and cloth fit checks. | **Idea** Appearance tied to character development. | [avatar guide][file47] · [armor guide][file48] · [RPG ideas L11][i11] |
| **Weapons and animation production** | **Tools** Weapon model sources, grip references, overhead swing assets and contact review. | **Checklist** Motion baking, comparison to live samples and multiplayer timing benchmarks. | [weapons guide][file49] · [overhead guide][file50] · [Plan L692][p692] |
| **Creature and NPC production** | **Tools** Imp and boss generation, Blackpine enemy rigs and contact frames, portraits and animation previews. | — | [imp guide][file30] · [road_enemies guide][file51] |
| **Settlement production** | **Tools** Resident and building assets, crowds, market props, shopkeepers, tavern models and lighting. | — | [havens guide][file27] · [market guide][file52] · [tavern guide][file28] |
| **Performance and rendering checks** | **Tools** Environment profiling and comparisons, movement benchmarks, crowd and pack cost, tavern and encounter pacing checks. | **Checklist** Playtest performance monitor and network budgets. | [environment.md][file26] · [profile.gd][file53] · [tavern_pacing.gd][file54] · [road_pacing.gd][file55] · [Plan L710][p710] |
| **Automated and manual regression** | **Tools** Headless game checks, rendered checks, party tests and Combat Lab playtest checklists.<br>**Beta** Isolated library, publication and UI suites. | **Open** Two-computer quest completion is still open. | [Game L673][r673] · [greataxe_review.md][file56] · [Guide L396][g396] · [RPG-12][t12] |

[Back to topics](#topics)

[r540]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L540
[file1]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/characters/slots.gd
[t24]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L57
[r545]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L545
[i11]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L11
[t36]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L66
[t40]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L69
[t87]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L217
[t100]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L218
[r101]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L101
[i16]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L16
[t139]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L64
[g110]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L110
[p515]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L515
[r93]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L93
[i517]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L517
[t34]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L63
[file2]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/PERKS.md
[p579]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L579
[t35]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L65
[g115]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L115
[j63]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L63
[r47]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L47
[p519]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L519
[t110]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L158
[i537]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L537
[i343]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L343
[p543]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L543
[g63]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L63
[p46]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L46
[t140]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L132
[t141]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L131
[t142]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L130
[t143]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L129
[file3]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/player/stamina.gd
[r79]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L79
[g354]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L354
[i160]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L160
[t38]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L67
[file4]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/player/player.gd
[r39]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L39
[i408]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L408
[i421]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L421
[t6]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L27
[t15]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L46
[t105]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L47
[file5]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/player/camera_arm.gd
[file6]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/player/camera_clearance.gd
[j374]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L374
[t7]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L28
[t115]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L185
[r117]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L117
[i439]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L439
[t81]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L78
[t82]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L79
[r123]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L123
[i503]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L503
[t39]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L68
[r43]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L43
[i632]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L632
[t27]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L60
[r595]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L595
[g41]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L41
[i447]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L447
[i727]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L727
[file7]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/levels/world/terrain.gd
[i580]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L580
[j398]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L398
[i696]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L696
[i760]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L760
[i794]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L794
[i1030]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L1030
[j491]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L491
[i1072]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L1072
[j512]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L512
[file8]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/enemies/detection.gd
[i824]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L824
[t28]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L61
[file9]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/player/footsteps.gd
[i844]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L844
[t78]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L174
[t80]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L175
[j469]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L469
[c69]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L69
[t18]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L52
[r562]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L562
[file10]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/inventory/gear.gd
[t14]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L45
[r571]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L571
[r259]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L259
[p269]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L269
[r573]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L573
[g43]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L43
[t56]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L206
[t57]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L207
[t58]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L208
[t59]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L209
[t61]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L211
[t62]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L212
[t63]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L213
[t88]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L82
[t104]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L84
[r195]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L195
[i37]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L37
[i493]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L493
[r589]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L589
[p77]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L77
[t16]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L48
[t101]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L49
[t106]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L215
[t108]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L216
[r623]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L623
[p99]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L99
[t60]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L210
[t102]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L83
[g23]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L23
[file11]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/game_data/armour.gd
[p47]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L47
[t144]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L128
[p654]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L654
[p661]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L661
[j296]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L296
[p717]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L717
[p737]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L737
[p676]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L676
[p943]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L943
[p1154]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1154
[i22]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L22
[j150]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L150
[file12]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/bridge.gd
[r239]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L239
[p1590]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1590
[r638]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L638
[file13]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/BEASTIARY.md
[t64]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L214
[t65]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L166
[r243]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L243
[p108]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L108
[p153]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L153
[t94]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L190
[j111]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L111
[p863]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L863
[t19]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L53
[t20]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L54
[t21]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L55
[r431]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L431
[file14]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/player/melee.gd
[p292]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L292
[p650]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L650
[t25]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L58
[t66]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L76
[r303]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L303
[file15]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/player/grip_solver.gd
[t41]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L71
[t44]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L104
[t45]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L105
[t46]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L106
[t47]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L107
[t48]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L109
[t49]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L137
[t50]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L138
[t51]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L139
[t52]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L140
[t53]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L141
[t79]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L77
[t83]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L80
[t85]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L81
[t98]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L108
[r634]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L634
[p451]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L451
[p484]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L484
[t26]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L59
[file16]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/parry_lab.gd
[c13]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L13
[p437]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L437
[p507]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L507
[i189]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L189
[r285]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L285
[r293]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L293
[p599]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L599
[t69]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L75
[t70]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L74
[t71]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L73
[t75]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L72
[t77]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L173
[r482]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L482
[r518]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L518
[t29]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L62
[file17]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/enemies/reaction.gd
[c120]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L120
[p315]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L315
[p356]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L356
[r478]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L478
[p389]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L389
[i206]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L206
[l72]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/README.md?plain=1#L72
[p1047]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1047
[i966]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L966
[i1122]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L1122
[p492]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L492
[r297]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L297
[c132]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L132
[p584]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L584
[r69]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L69
[file18]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/SPELL_BOOK.md
[t111]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L159
[r83]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L83
[file19]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/spells/stasis.gd
[t161]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L160
[file20]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/status.md
[file21]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/enemies/melee_enemy.gd
[file22]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/game_data/character_stats.gd
[p850]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L850
[p866]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L866
[p841]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L841
[p1005]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1005
[p1037]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1037
[p853]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L853
[p1063]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1063
[g200]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L200
[g226]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L226
[p845]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L845
[t157]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L89
[g220]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L220
[j95]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L95
[r7]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L7
[file23]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/levels/test_level.gd
[t3]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L18
[t5]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L26
[r251]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L251
[file24]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/levels/world/valley_layout.gd
[t68]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L168
[r164]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L164
[i390]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L390
[t89]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L182
[t90]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L183
[t99]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L193
[r172]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L172
[file25]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/levels/world/north_road/route_map.gd
[t95]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L191
[r187]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L187
[r237]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L237
[t91]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L186
[t125]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L196
[t113]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L184
[r189]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L189
[r257]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L257
[file26]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/docs/environment.md
[t72]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L169
[t73]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L170
[t112]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L197
[r155]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L155
[p873]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L873
[t74]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L171
[p861]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L861
[p885]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L885
[r235]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L235
[r191]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L191
[t92]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L187
[t93]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L188
[t109]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L189
[r207]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L207
[t118]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L195
[file27]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/havens/README.md
[t116]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L219
[r231]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L231
[file28]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/tavern/README.md
[t117]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L194
[t17]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L50
[t103]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L51
[t10]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L37
[t11]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L38
[t12]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L39
[r269]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L269
[r291]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L291
[file29]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/multiplayer/practice.gd
[r468]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L468
[file30]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/imp/README.md
[t55]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L205
[t114]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L85
[t136]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L86
[r496]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L496
[t155]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L91
[t159]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L204
[t160]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L203
[c55]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L55
[g350]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L350
[p1407]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1407
[p1461]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1461
[p1522]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1522
[i376]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L376
[r646]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L646
[file31]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/multiplayer/lobby.gd
[t4]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L19
[t8]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L29
[t23]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L56
[r652]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L652
[file32]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/multiplayer/companion.gd
[i1149]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/IDEAS.md?plain=1#L1149
[t9]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L30
[r653]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L653
[file33]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/multiplayer/party_hud.gd
[t129]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L155
[r665]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L665
[j564]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L564
[t22]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L31
[t96]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L192
[t32]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L156
[r9]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L9
[r45]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L45
[file34]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/menu/controls.gd
[t37]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L161
[t42]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L162
[t76]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L172
[r61]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L61
[t33]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L157
[r138]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L138
[t30]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L147
[t31]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L148
[t119]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L149
[t120]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L150
[t122]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L153
[t153]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L151
[r154]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L154
[t123]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L154
[r156]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L156
[r444]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L444
[t67]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L167
[t84]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L176
[t121]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L152
[r615]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L615
[file35]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/player/locomotion.gd
[j358]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L358
[t43]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L163
[t86]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L70
[r448]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L448
[file36]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/enemies/gore/wounds.gd
[t54]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L164
[t107]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L165
[g13]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L13
[p49]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L49
[p1582]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1582
[t135]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L135
[t137]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L134
[g378]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L378
[p1210]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1210
[j73]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L73
[t147]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L125
[g17]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L17
[g284]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L284
[p231]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L231
[t145]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L127
[t146]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L126
[t148]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L124
[file37]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/game_data/inheritance.gd
[p1125]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1125
[t149]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L123
[t150]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L122
[g385]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L385
[p1184]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1184
[p1204]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1204
[t151]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L121
[g323]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L323
[g331]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L331
[g299]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L299
[g313]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L313
[j23]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L23
[j29]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L29
[t152]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L120
[g186]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L186
[j11]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L11
[g198]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L198
[g348]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L348
[file38]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/game_data/game_rules.gd
[g118]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L118
[file39]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/game_data/stat_owners.gd
[t154]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L119
[g144]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L144
[p29]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L29
[g162]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L162
[g196]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L196
[j120]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L120
[t156]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L90
[g47]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L47
[p932]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L932
[g242]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L242
[p1642]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1642
[t158]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L88
[g232]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L232
[j132]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L132
[g255]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L255
[t162]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L87
[p773]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L773
[j126]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L126
[g113]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L113
[p1140]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1140
[p27]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L27
[p796]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L796
[l7]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/README.md?plain=1#L7
[l32]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/README.md?plain=1#L32
[l167]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/README.md?plain=1#L167
[t97]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L136
[l97]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/README.md?plain=1#L97
[l176]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/README.md?plain=1#L176
[file40]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/greataxe_checklist.md
[c167]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L167
[g102]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L102
[p289]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L289
[t124]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L110
[g75]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L75
[p1349]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1349
[t138]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L133
[g353]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L353
[p1355]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1355
[t126]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L111
[c91]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L91
[c105]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L105
[t127]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L112
[t128]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L113
[t130]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L114
[c33]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L33
[t131]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L115
[t133]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L117
[p1455]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1455
[p1570]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1570
[t132]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L116
[c81]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/combat_lab_beta/README.md?plain=1#L81
[t134]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L118
[p65]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L65
[p69]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L69
[j274]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L274
[j260]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L260
[j352]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L352
[j368]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L368
[j566]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L566
[j536]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L536
[p1301]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1301
[p1320]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1320
[p1617]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1617
[j67]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/IDEAS.md?plain=1#L67
[p1293]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1293
[p1623]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L1623
[g290]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L290
[p237]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L237
[file41]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/avatar/CC0.md
[file42]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/assets/world/CREDITS.md
[file43]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/assets/menu/CREDITS.md
[file44]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/assets/inventory/prompts.md
[file45]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/assets/audio/footsteps/README.md
[r5]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L5
[r673]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L673
[file46]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/AGENTS.md
[t1]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L16
[t2]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L17
[r791]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/README.md?plain=1#L791
[t13]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md?plain=1#L20
[file47]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/avatar/README.md
[file48]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/armor/README.md
[file49]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/weapons/README.md
[file50]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/overhead/README.md
[p692]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L692
[file51]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/road_enemies/README.md
[file52]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/market/README.md
[file53]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/environment/profile.gd
[file54]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tests/tavern_pacing.gd
[file55]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tests/road_pacing.gd
[p710]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/refinement_checklist.md?plain=1#L710
[file56]: https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/tools/combat_lab/greataxe_review.md
[g396]: https://github.com/crazyrobban/asymetriskt_rpg/blob/057bbb76002e689bddfecbc48e9614675e17ec3e/tools/game_lab/README.md?plain=1#L396
