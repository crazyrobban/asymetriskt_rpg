# Game Systems

Review checklist for gameplay systems, individual mechanics and the tools that support them.

[Recommended implementation order](GAME_SYSTEM_DEPENDENCIES.md#recommended-sequence) · [Dependency map](GAME_SYSTEM_DEPENDENCIES.md#reading-the-map) · [First co-op quest](GAME_SYSTEM_DEPENDENCIES.md#main-task-dependencies)

Select a checklist name to see its prerequisites and a proposed check. These links record the dependency review. The boxes remain for team decisions.

[Game Lab proposal](#how-game-lab-could-support-each-module) · [First test](#first-test-with-erik-and-frostbite) · [Earlier proposals](#earlier-proposals-to-review) · [Gameplay candidates](#gameplay-candidates) · [Technical candidates](#technical-candidates) · [Optional ideas](#optional-ideas) · [Inventory checklist](#inventory-checklist)

**A check means the team has reviewed the scope.** Record the decision beside the entry, including any prerequisite and where to find agreed work. An unchecked entry can already have working code. Several entries can share a mechanic, an editor or a test. Keep an idea as a possibility, evaluate it as a candidate, link it to a plan, or record why it overlaps another entry.

The [inventory](SYSTEM_INVENTORY.md) documents current behaviour and evidence. The [Game Lab checklist](tools/game_lab/refinement_checklist.md#proposed-implementation-priorities) and [task register](TASKS.md) retain their existing implementation order and commitments. The 41 review topics below expand on the original 150 entries. They overlap by design.

## How Game Lab could support each module

**Proposal for discussion.** Give designers one place to create an entity, test a draft and publish a version that the game can use. Add specialised editors and tests when a mechanic needs them. Keep ordinary creation simple, with defaults, visible changes and a way to reset overrides.

| What is shared? | Frostbite example | Where it belongs |
| --- | --- | --- |
| Definition | Frostbite has a stable ID, an axe type, a model reference and base damage. | The existing [Game Data library](game_data/library.gd) holds linked, typed definitions. Keep [drafts](game_data/project_library.gd) and [published data](game_data/published_library.gd) separate. |
| Behaviour | Resolve an attack from the weapon, wielder and target. | Use the same gameplay rules in Playtest and the game. Keep Godot physics, collisions and animation playback in the running scene. |
| Individual state | Erik owns one copy. A second copy can carry a different rune. A particular enemy has two stacks of Chilled. | Track changes on the relevant item, actor or world instance. Decide which values are saved or synchronised. Leave the definition unchanged. |
| Testing | Give Erik a draft axe, spawn a target and explain the damage. | Game Lab supplies the temporary setup, controls and inspection. The game runs independently of the editor. |

### Pipeline for a module

Use these questions when adding a capability. A mechanic can use existing fields and a small Playtest case. A testing tool such as a latency monitor may have no publishable data at all.

| Stage | What to establish |
| --- | --- |
| 1. Identify prerequisites | Name the smallest player action to demonstrate. Check existing Godot features, shared code and required data. Describe any missing capability. |
| 2. Create and link | Reuse existing types, properties, IDs and validation. Add type-specific fields only where needed. Let designers save unfinished drafts. |
| 3. Implement the rule | Identify what reads the data, what changes during play and which rules are shared. Respect modifier permissions and safety limits. |
| 4. Test the draft | Set up the smallest repeatable scenario. Show inputs, results and why anything was ignored. Keep test state isolated. |
| 5. Review and publish | Show affected definitions and unresolved dependencies. Make preview-only behaviour explicit. Preserve the last working publication if validation fails. |
| 6. Verify in the game | Load the published version without the editor. Compare results with Playtest under the same conditions. Check persistence, co-op and older content where relevant. |

### First test with Erik and Frostbite

**Current limit.** The [game reader](game_data/game_rules.gd) supports selected timing and damage values for the bound great axe and selected Raider and Imp settings. The [draft bridge](tools/game_lab/bridge.gd) supports additional previews. Publishing an axe does not automatically add a distinct item to Erik's inventory.

**Proposed order for this example**

1. Create Frostbite as a distinct weapon definition using an existing supported great axe model and moveset. Give it a recognisable damage value. Keep the ordinary axe available.
2. Resolve a published weapon by its definition ID. Grant Erik one copy through a test scenario. Equip either weapon, attack the same target and switch back. Verify that only Frostbite changes.
3. Save and reload Erik with both items. Change the draft and confirm the game still uses the previous publication. Publish again, reload and compare with Playtest. Check how a missing definition is reported.
4. For co-op, check that both players see the same equipped item and result, including after reconnecting. Verify that two copies retain independent changes.

**Expand when a mechanic needs it.** Chilled needs a confirmed hit, an effect and status state on the target. Stacking rules matter when repeated applications or competing contributions need resolving. Freezing water needs a surface and a transformation rule. Slipping needs movement to read the changed surface. These extensions can be tested separately from equipping an axe.

## Earlier proposals to review

These subjects already appear in the project in some form. Review whether each needs its own entry or belongs under an existing one.

- [ ] **[Healing and recovery](GAME_SYSTEM_DEPENDENCIES.md#g1)** — Healing modifiers, bandages, antidotes, life steal and limits on recovery.
- [ ] **[Rescue and assistance](GAME_SYSTEM_DEPENDENCIES.md#g2)** — Catch a fall, pull a teammate from water or [carry an unconscious ally](IDEAS.md?plain=1#L715).
- [ ] **[Factions and relationships](GAME_SYSTEM_DEPENDENCIES.md#g3)** — Define membership, reputation, traditions and initial disposition.
- [ ] **[Companions](GAME_SYSTEM_DEPENDENCIES.md#g4)** — Review experience, learned techniques and how a companion stays with the party.
- [ ] **[Pathfinding](GAME_SYSTEM_DEPENDENCIES.md#g5)** — Check routes against movement capabilities, obstacles, hazards and changes to terrain.
- [ ] **[Cooperative communication](GAME_SYSTEM_DEPENDENCIES.md#g6)** — Try contextual pings for targets, requests for help and coordinated attacks.
- [ ] **[Experience distribution](GAME_SYSTEM_DEPENDENCIES.md#g7)** — Define shared and individual credit. Check repeated kills after resurrection.
- [ ] **[Interaction ownership](GAME_SYSTEM_DEPENDENCIES.md#g8)** — Resolve simultaneous pickups, exclusive chest access and consumption of a shared charge. Check disconnection during use.
- [ ] **[Gameplay data migration](GAME_SYSTEM_DEPENDENCIES.md#g9)** — Preserve IDs, links and defaults when an authored definition changes format.

## Gameplay candidates

- [ ] **[Death, incapacitation and revival](GAME_SYSTEM_DEPENDENCIES.md#g10)** — Decide what a downed player can do, who can revive them, what survives death and how a defeated party returns.
- [ ] **[Time and world progression](GAME_SYSTEM_DEPENDENCIES.md#g11)** — Decide how day and night, weather, schedules, restocking, repopulation and temporary effects advance in unloaded areas.
- [ ] **[Relationships and hostility](GAME_SYSTEM_DEPENDENCIES.md#g12)** — Test friendly fire, witnesses, charm and temporary alliances. Decide who can target whom after a change.
- [ ] **[Threat and enemy attention](GAME_SYSTEM_DEPENDENCIES.md#g13)** — Compare damage, healing, taunts, distraction, protection and losing pursuit.
- [ ] **[Summoning and controlled entities](GAME_SYSTEM_DEPENDENCIES.md#g14)** — Review ownership, inherited stats, commands, auras and kill credit for summons, constructs, traps and controlled enemies.
- [ ] **[World resources and gathering](GAME_SYSTEM_DEPENDENCIES.md#g15)** — Review mining, woodcutting, herbs, hunting, tools, quality, depletion and regrowth.
- [ ] **[Encounter management](GAME_SYSTEM_DEPENDENCIES.md#g16)** — Define start, end, reset, merging, reinforcements, surrender, boss phases, party scaling and late participation.
- [ ] **[Knowledge and information](GAME_SYSTEM_DEPENDENCIES.md#g17)** — Decide which discoveries, item identities, recipes, weaknesses and locations are personal or shared.
- [ ] **[Crime and consequences](GAME_SYSTEM_DEPENDENCIES.md#g18)** — Consider property rights, trespassing, witnesses, stolen goods, guards, bounties and reputation.
- [ ] **[Cooperative quest management](GAME_SYSTEM_DEPENDENCIES.md#g19)** — Reconcile shared objectives in RPG-10 with dialogue range in RPG-103 and late joining in RPG-96. Cover lost keys, abandonment, failure and conflicting choices.

## Technical candidates

- [ ] **[Multiplayer content compatibility](GAME_SYSTEM_DEPENDENCIES.md#g20)** — What happens if two machines have different published versions of Frostbite?
- [ ] **[Gameplay save migration](GAME_SYSTEM_DEPENDENCIES.md#g21)** — What happens to Erik's saved copy if Frostbite changes or disappears?
- [ ] **[Simultaneous action resolution](GAME_SYSTEM_DEPENDENCIES.md#g22)** — What happens when fire and frost reach the same surface together?
- [ ] **[Randomness and reproducibility](GAME_SYSTEM_DEPENDENCIES.md#g23)** — Can a test repeat a critical hit and then vary only the roll?
- [ ] **[World state persistence](GAME_SYSTEM_DEPENDENCIES.md#g24)** — Does a destroyed bridge stay destroyed after returning, reloading or changing host?
- [ ] **[Gameplay event history](GAME_SYSTEM_DEPENDENCIES.md#g25)** — Can we explain a death from the events, modifiers and sources involved?
- [ ] **[Localization](GAME_SYSTEM_DEPENDENCIES.md#g26)** — Can translated tooltips describe generated conditions, values, units and plural forms?
- [ ] **[Accessibility](GAME_SYSTEM_DEPENDENCIES.md#g27)** — Can players recognise warnings with sound disabled or without relying on colour? Consider subtitles and text sizing.
- [ ] **[Gameplay debugging](GAME_SYSTEM_DEPENDENCIES.md#g28)** — Can designers inspect rules and change temporary state without editing published content?
- [ ] **[Automated gameplay scenarios](GAME_SYSTEM_DEPENDENCIES.md#g29)** — Can a saved Playtest case run again and report a changed outcome?

## Optional ideas

- [ ] [Hunger, thirst and fatigue](GAME_SYSTEM_DEPENDENCIES.md#g30)
- [ ] [Temperature and exposure](GAME_SYSTEM_DEPENDENCIES.md#g31)
- [ ] [Disease and long-term injuries](GAME_SYSTEM_DEPENDENCIES.md#g32)
- [ ] [Mounts and mounted combat](GAME_SYSTEM_DEPENDENCIES.md#g33)
- [ ] [Housing and construction](GAME_SYSTEM_DEPENDENCIES.md#g34)
- [ ] [Camping and resting](GAME_SYSTEM_DEPENDENCIES.md#g35)
- [ ] [Dynamic world events](GAME_SYSTEM_DEPENDENCIES.md#g36)
- [ ] [NPC memory and relationships](GAME_SYSTEM_DEPENDENCIES.md#g37)
- [ ] [Destructible terrain](GAME_SYSTEM_DEPENDENCIES.md#g38)
- [ ] [Procedurally generated quests](GAME_SYSTEM_DEPENDENCIES.md#g39)
- [ ] [Player trading and contracts](GAME_SYSTEM_DEPENDENCIES.md#g40)
- [ ] [Transportation and vehicles](GAME_SYSTEM_DEPENDENCIES.md#g41)

## Inventory checklist

Each topic links to the original evidence table. Review existing behaviour alongside planned extensions. Record whether Game Lab needs an editor, a test, both or neither for the use case.

### [Players and progression](SYSTEM_INVENTORY.md#players-and-progression)

- [ ] [Character slots and saves](GAME_SYSTEM_DEPENDENCIES.md#g42)
- [ ] [Appearance and portraits](GAME_SYSTEM_DEPENDENCIES.md#g43)
- [ ] [Class and subclass choice](GAME_SYSTEM_DEPENDENCIES.md#g44)
- [ ] [Race and build templates](GAME_SYSTEM_DEPENDENCIES.md#g45)
- [ ] [Experience and level progression](GAME_SYSTEM_DEPENDENCIES.md#g46)
- [ ] [Perks and unlocking](GAME_SYSTEM_DEPENDENCIES.md#g47)
- [ ] [Fighter generation](GAME_SYSTEM_DEPENDENCIES.md#g48)
- [ ] [Skill bar and loadouts](GAME_SYSTEM_DEPENDENCIES.md#g49)
- [ ] [Skill acquisition and discovery](GAME_SYSTEM_DEPENDENCIES.md#g50)
- [ ] [Passive skills and capacity](GAME_SYSTEM_DEPENDENCIES.md#g51)
- [ ] [Proficiency and weighted rewards](GAME_SYSTEM_DEPENDENCIES.md#g52)
- [ ] [Health, stamina and mana](GAME_SYSTEM_DEPENDENCIES.md#g53)

### [Movement and perception](SYSTEM_INVENTORY.md#movement-and-perception)

- [ ] [Locomotion and posture](GAME_SYSTEM_DEPENDENCIES.md#g54)
- [ ] [Camera and clearance](GAME_SYSTEM_DEPENDENCIES.md#g55)
- [ ] [Target locking and facing](GAME_SYSTEM_DEPENDENCIES.md#g56)
- [ ] [Dodge techniques](GAME_SYSTEM_DEPENDENCIES.md#g57)
- [ ] [Jumping, landing and falls](GAME_SYSTEM_DEPENDENCIES.md#g58)
- [ ] [Load and mobility](GAME_SYSTEM_DEPENDENCIES.md#g59)
- [ ] [Terrain traversal and traction](GAME_SYSTEM_DEPENDENCIES.md#g60)
- [ ] [Swimming, diving and climbing](GAME_SYSTEM_DEPENDENCIES.md#g61)
- [ ] [Body contact and pushing](GAME_SYSTEM_DEPENDENCIES.md#g62)
- [ ] [Movement assistance](GAME_SYSTEM_DEPENDENCIES.md#g63)
- [ ] [Stealth and concealment](GAME_SYSTEM_DEPENDENCIES.md#g64)
- [ ] [Footsteps and surfaces](GAME_SYSTEM_DEPENDENCIES.md#g65)
- [ ] [Noise propagation](GAME_SYSTEM_DEPENDENCIES.md#g66)
- [ ] [Perception and investigation](GAME_SYSTEM_DEPENDENCIES.md#g67)

### [Equipment and economy](SYSTEM_INVENTORY.md#equipment-and-economy)

- [ ] [Backpack and equipment](GAME_SYSTEM_DEPENDENCIES.md#g68)
- [ ] [Individual item identity](GAME_SYSTEM_DEPENDENCIES.md#g69)
- [ ] [Weapons and damage data](GAME_SYSTEM_DEPENDENCIES.md#g70)
- [ ] [Equipment requirements](GAME_SYSTEM_DEPENDENCIES.md#g71)
- [ ] [Body armour and clothing](GAME_SYSTEM_DEPENDENCIES.md#g72)
- [ ] [Shields and item wear](GAME_SYSTEM_DEPENDENCIES.md#g73)
- [ ] [Equipment materials](GAME_SYSTEM_DEPENDENCIES.md#g74)
- [ ] [Protection by body part](GAME_SYSTEM_DEPENDENCIES.md#g75)
- [ ] [Penetration and shared armour reduction](GAME_SYSTEM_DEPENDENCIES.md#g76)
- [ ] [Sharpness and equipment traits](GAME_SYSTEM_DEPENDENCIES.md#g77)
- [ ] [Runes, crafting and enchantments](GAME_SYSTEM_DEPENDENCIES.md#g78)
- [ ] [Consumables and ammunition](GAME_SYSTEM_DEPENDENCIES.md#g79)
- [ ] [Loot containers and rewards](GAME_SYSTEM_DEPENDENCIES.md#g80)
- [ ] [Currencies and merchants](GAME_SYSTEM_DEPENDENCIES.md#g81)
- [ ] [Crafting and social statistics](GAME_SYSTEM_DEPENDENCIES.md#g82)
- [ ] [Lockpicking, theft and traps](GAME_SYSTEM_DEPENDENCIES.md#g83)

### [Attacks and defence](SYSTEM_INVENTORY.md#attacks-and-defence)

- [ ] [Attack input and contact](GAME_SYSTEM_DEPENDENCIES.md#g84)
- [ ] [Weapon stances and grips](GAME_SYSTEM_DEPENDENCIES.md#g85)
- [ ] [Block and damage reduction](GAME_SYSTEM_DEPENDENCIES.md#g86)
- [ ] [Parry and guard break](GAME_SYSTEM_DEPENDENCIES.md#g87)
- [ ] [Melee openings and finishers](GAME_SYSTEM_DEPENDENCIES.md#g88)
- [ ] [Ranged combat](GAME_SYSTEM_DEPENDENCIES.md#g89)
- [ ] [Impact and interruption](GAME_SYSTEM_DEPENDENCIES.md#g90)
- [ ] [Pushback and displacement](GAME_SYSTEM_DEPENDENCIES.md#g91)
- [ ] [Structural damage and recovery](GAME_SYSTEM_DEPENDENCIES.md#g92)
- [ ] [Action permissions and cancels](GAME_SYSTEM_DEPENDENCIES.md#g93)
- [ ] [Attack assistance and commitment](GAME_SYSTEM_DEPENDENCIES.md#g94)
- [ ] [Skill application rules](GAME_SYSTEM_DEPENDENCIES.md#g95)
- [ ] [Cooperative combat and combos](GAME_SYSTEM_DEPENDENCIES.md#g96)

### [Magic, effects and conditions](SYSTEM_INVENTORY.md#magic-effects-and-conditions)

- [ ] [Spell book and channeling](GAME_SYSTEM_DEPENDENCIES.md#g97)
- [ ] [Dimension Door](GAME_SYSTEM_DEPENDENCIES.md#g98)
- [ ] [Stasis](GAME_SYSTEM_DEPENDENCIES.md#g99)
- [ ] [Named ailments](GAME_SYSTEM_DEPENDENCIES.md#g100)
- [ ] [Timed combat effects](GAME_SYSTEM_DEPENDENCIES.md#g101)
- [ ] [Triggers and effect results](GAME_SYSTEM_DEPENDENCIES.md#g102)
- [ ] [Status instances and stacking](GAME_SYSTEM_DEPENDENCIES.md#g103)
- [ ] [Status interactions and removal](GAME_SYSTEM_DEPENDENCIES.md#g104)
- [ ] [Control recovery](GAME_SYSTEM_DEPENDENCIES.md#g105)
- [ ] [Condition evaluation](GAME_SYSTEM_DEPENDENCIES.md#g106)
- [ ] [Tags and matching](GAME_SYSTEM_DEPENDENCIES.md#g107)

### [World and environment](SYSTEM_INVENTORY.md#world-and-environment)

- [ ] [Sandbox and quest courtyard](GAME_SYSTEM_DEPENDENCIES.md#g108)
- [ ] [Seeded landscape generation](GAME_SYSTEM_DEPENDENCIES.md#g109)
- [ ] [Connected zones and biomes](GAME_SYSTEM_DEPENDENCIES.md#g110)
- [ ] [Route map, signs and discovery](GAME_SYSTEM_DEPENDENCIES.md#g111)
- [ ] [Streaming and world travel](GAME_SYSTEM_DEPENDENCIES.md#g112)
- [ ] [Caves and lighting](GAME_SYSTEM_DEPENDENCIES.md#g113)
- [ ] [Ground, water and vegetation rendering](GAME_SYSTEM_DEPENDENCIES.md#g114)
- [ ] [Weather and climate](GAME_SYSTEM_DEPENDENCIES.md#g115)
- [ ] [Surface types and properties](GAME_SYSTEM_DEPENDENCIES.md#g116)
- [ ] [Area occupancy and propagation](GAME_SYSTEM_DEPENDENCIES.md#g117)
- [ ] [Elemental transformations](GAME_SYSTEM_DEPENDENCIES.md#g118)
- [ ] [Environmental hazards and credit](GAME_SYSTEM_DEPENDENCIES.md#g119)
- [ ] [Interactive and breakable scenery](GAME_SYSTEM_DEPENDENCIES.md#g120)
- [ ] [World encounters and points of interest](GAME_SYSTEM_DEPENDENCIES.md#g121)
- [ ] [Sanctuaries and checkpoints](GAME_SYSTEM_DEPENDENCIES.md#g122)

### [NPCs, encounters and quests](SYSTEM_INVENTORY.md#npcs-encounters-and-quests)

- [ ] [Resident routines and settlements](GAME_SYSTEM_DEPENDENCIES.md#g123)
- [ ] [Tavern and shared interaction](GAME_SYSTEM_DEPENDENCIES.md#g124)
- [ ] [Conversation and voting](GAME_SYSTEM_DEPENDENCIES.md#g125)
- [ ] [Quest objectives and shared pickups](GAME_SYSTEM_DEPENDENCIES.md#g126)
- [ ] [Raider and combat practice](GAME_SYSTEM_DEPENDENCIES.md#g127)
- [ ] [Demon Imp and warband](GAME_SYSTEM_DEPENDENCIES.md#g128)
- [ ] [Boss encounters](GAME_SYSTEM_DEPENDENCIES.md#g129)
- [ ] [Blackpine Pass and enemy roster](GAME_SYSTEM_DEPENDENCIES.md#g130)
- [ ] [NPC decision profiles](GAME_SYSTEM_DEPENDENCIES.md#g131)
- [ ] [Choice scoring and commitment](GAME_SYSTEM_DEPENDENCIES.md#g132)

### [Multiplayer and session state](SYSTEM_INVENTORY.md#multiplayer-and-session-state)

- [ ] [Hosting and joining](GAME_SYSTEM_DEPENDENCIES.md#g133)
- [ ] [Movement and remote players](GAME_SYSTEM_DEPENDENCIES.md#g134)
- [ ] [Loading and party awareness](GAME_SYSTEM_DEPENDENCIES.md#g135)
- [ ] [Host migration](GAME_SYSTEM_DEPENDENCIES.md#g136)
- [ ] [Shared world persistence](GAME_SYSTEM_DEPENDENCIES.md#g137)
- [ ] [Party communication](GAME_SYSTEM_DEPENDENCIES.md#g138)

### [Interface, presentation and accessibility](SYSTEM_INVENTORY.md#interface-presentation-and-accessibility)

- [ ] [Menus, input and game state](GAME_SYSTEM_DEPENDENCIES.md#g139)
- [ ] [Character pages and HUD](GAME_SYSTEM_DEPENDENCIES.md#g140)
- [ ] [Display and rendering settings](GAME_SYSTEM_DEPENDENCIES.md#g141)
- [ ] [Effects and comfort controls](GAME_SYSTEM_DEPENDENCIES.md#g142)
- [ ] [Sound and music](GAME_SYSTEM_DEPENDENCIES.md#g143)
- [ ] [Character motion and clothing](GAME_SYSTEM_DEPENDENCIES.md#g144)
- [ ] [Wounds, death and feedback](GAME_SYSTEM_DEPENDENCIES.md#g145)

### [Game Lab data and calculations](SYSTEM_INVENTORY.md#game-lab-data-and-calculations)

- [ ] [Game Data workspace](GAME_SYSTEM_DEPENDENCIES.md#g146)
- [ ] [Definitions and properties](GAME_SYSTEM_DEPENDENCIES.md#g147)
- [ ] [Project library and identity](GAME_SYSTEM_DEPENDENCIES.md#g148)
- [ ] [Inheritance and overrides](GAME_SYSTEM_DEPENDENCIES.md#g149)
- [ ] [Local and reusable entries](GAME_SYSTEM_DEPENDENCIES.md#g150)
- [ ] [Draft changes and recovery](GAME_SYSTEM_DEPENDENCIES.md#g151)
- [ ] [Review and publication](GAME_SYSTEM_DEPENDENCIES.md#g152)
- [ ] [Reminders and prerequisites](GAME_SYSTEM_DEPENDENCIES.md#g153)
- [ ] [Game integration](GAME_SYSTEM_DEPENDENCIES.md#g154)
- [ ] [Stat ownership and grants](GAME_SYSTEM_DEPENDENCIES.md#g155)
- [ ] [Modification permissions](GAME_SYSTEM_DEPENDENCIES.md#g156)
- [ ] [Modifier targeting and scope](GAME_SYSTEM_DEPENDENCIES.md#g157)
- [ ] [Trait authoring and parameters](GAME_SYSTEM_DEPENDENCIES.md#g158)
- [ ] [Stat resolution and precision](GAME_SYSTEM_DEPENDENCIES.md#g159)
- [ ] [Dependencies and inspection](GAME_SYSTEM_DEPENDENCIES.md#g160)
- [ ] [Formula engine](GAME_SYSTEM_DEPENDENCIES.md#g161)
- [ ] [Stacking groups](GAME_SYSTEM_DEPENDENCIES.md#g162)
- [ ] [Duplicate grant handling](GAME_SYSTEM_DEPENDENCIES.md#g163)
- [ ] [Reusable calculation profiles](GAME_SYSTEM_DEPENDENCIES.md#g164)

### [Animation, editors and Playtest](SYSTEM_INVENTORY.md#animation-editors-and-playtest)

- [ ] [Original Combat Lab](GAME_SYSTEM_DEPENDENCIES.md#g165)
- [ ] [Great axe transition studies](GAME_SYSTEM_DEPENDENCIES.md#g166)
- [ ] [Action editing and playback](GAME_SYSTEM_DEPENDENCIES.md#g167)
- [ ] [Animation library and movesets](GAME_SYSTEM_DEPENDENCIES.md#g168)
- [ ] [Chains and pose comparison](GAME_SYSTEM_DEPENDENCIES.md#g169)
- [ ] [Combat configuration](GAME_SYSTEM_DEPENDENCIES.md#g170)
- [ ] [Training and sparring](GAME_SYSTEM_DEPENDENCIES.md#g171)
- [ ] [NPC testing and diagnostics](GAME_SYSTEM_DEPENDENCIES.md#g172)
- [ ] [Encounter editor](GAME_SYSTEM_DEPENDENCIES.md#g173)
- [ ] [Game Lab combat simulation](GAME_SYSTEM_DEPENDENCIES.md#g174)
- [ ] [Scenario comparison](GAME_SYSTEM_DEPENDENCIES.md#g175)
- [ ] [Environment and arena editor](GAME_SYSTEM_DEPENDENCIES.md#g176)
- [ ] [Movement editor and monitor](GAME_SYSTEM_DEPENDENCIES.md#g177)
- [ ] [Network simulation](GAME_SYSTEM_DEPENDENCIES.md#g178)
- [ ] [Model library and attachments](GAME_SYSTEM_DEPENDENCIES.md#g179)
- [ ] [Authoring navigation and consistency](GAME_SYSTEM_DEPENDENCIES.md#g180)
- [ ] [Visibility and search](GAME_SYSTEM_DEPENDENCIES.md#g181)
- [ ] [Content collaboration](GAME_SYSTEM_DEPENDENCIES.md#g182)

### [Production and verification](SYSTEM_INVENTORY.md#production-and-verification)

- [ ] [Asset sources and credits](GAME_SYSTEM_DEPENDENCIES.md#g183)
- [ ] [Project setup](GAME_SYSTEM_DEPENDENCIES.md#g184)
- [ ] [Build and distribution](GAME_SYSTEM_DEPENDENCIES.md#g185)
- [ ] [Character and armour production](GAME_SYSTEM_DEPENDENCIES.md#g186)
- [ ] [Weapons and animation production](GAME_SYSTEM_DEPENDENCIES.md#g187)
- [ ] [Creature and NPC production](GAME_SYSTEM_DEPENDENCIES.md#g188)
- [ ] [Settlement production](GAME_SYSTEM_DEPENDENCIES.md#g189)
- [ ] [Performance and rendering checks](GAME_SYSTEM_DEPENDENCIES.md#g190)
- [ ] [Automated and manual regression](GAME_SYSTEM_DEPENDENCIES.md#g191)
