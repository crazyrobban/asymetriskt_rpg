# Game Systems

Review checklist for gameplay systems, individual mechanics and the tools that support them.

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

- [ ] **Healing and recovery** — Healing modifiers, bandages, antidotes, life steal and limits on recovery.
- [ ] **Rescue and assistance** — Catch a fall, pull a teammate from water or [carry an unconscious ally](IDEAS.md?plain=1#L715).
- [ ] **Factions and relationships** — Define membership, reputation, traditions and initial disposition.
- [ ] **Companions** — Review experience, learned techniques and how a companion stays with the party.
- [ ] **Pathfinding** — Check routes against movement capabilities, obstacles, hazards and changes to terrain.
- [ ] **Cooperative communication** — Try contextual pings for targets, requests for help and coordinated attacks.
- [ ] **Experience distribution** — Define shared and individual credit. Check repeated kills after resurrection.
- [ ] **Interaction ownership** — Resolve simultaneous pickups, exclusive chest access and consumption of a shared charge. Check disconnection during use.
- [ ] **Gameplay data migration** — Preserve IDs, links and defaults when an authored definition changes format.

## Gameplay candidates

- [ ] **Death, incapacitation and revival** — Decide what a downed player can do, who can revive them, what survives death and how a defeated party returns.
- [ ] **Time and world progression** — Decide how day and night, weather, schedules, restocking, repopulation and temporary effects advance in unloaded areas.
- [ ] **Relationships and hostility** — Test friendly fire, witnesses, charm and temporary alliances. Decide who can target whom after a change.
- [ ] **Threat and enemy attention** — Compare damage, healing, taunts, distraction, protection and losing pursuit.
- [ ] **Summoning and controlled entities** — Review ownership, inherited stats, commands, auras and kill credit for summons, constructs, traps and controlled enemies.
- [ ] **World resources and gathering** — Review mining, woodcutting, herbs, hunting, tools, quality, depletion and regrowth.
- [ ] **Encounter management** — Define start, end, reset, merging, reinforcements, surrender, boss phases, party scaling and late participation.
- [ ] **Knowledge and information** — Decide which discoveries, item identities, recipes, weaknesses and locations are personal or shared.
- [ ] **Crime and consequences** — Consider property rights, trespassing, witnesses, stolen goods, guards, bounties and reputation.
- [ ] **Cooperative quest management** — Reconcile shared objectives in RPG-10 with dialogue range in RPG-103 and late joining in RPG-96. Cover lost keys, abandonment, failure and conflicting choices.

## Technical candidates

- [ ] **Multiplayer content compatibility** — What happens if two machines have different published versions of Frostbite?
- [ ] **Gameplay save migration** — What happens to Erik's saved copy if Frostbite changes or disappears?
- [ ] **Simultaneous action resolution** — What happens when fire and frost reach the same surface together?
- [ ] **Randomness and reproducibility** — Can a test repeat a critical hit and then vary only the roll?
- [ ] **World state persistence** — Does a destroyed bridge stay destroyed after returning, reloading or changing host?
- [ ] **Gameplay event history** — Can we explain a death from the events, modifiers and sources involved?
- [ ] **Localization** — Can translated tooltips describe generated conditions, values, units and plural forms?
- [ ] **Accessibility** — Can players recognise warnings with sound disabled or without relying on colour? Consider subtitles and text sizing.
- [ ] **Gameplay debugging** — Can designers inspect rules and change temporary state without editing published content?
- [ ] **Automated gameplay scenarios** — Can a saved Playtest case run again and report a changed outcome?

## Optional ideas

- [ ] Hunger, thirst and fatigue
- [ ] Temperature and exposure
- [ ] Disease and long-term injuries
- [ ] Mounts and mounted combat
- [ ] Housing and construction
- [ ] Camping and resting
- [ ] Dynamic world events
- [ ] NPC memory and relationships
- [ ] Destructible terrain
- [ ] Procedurally generated quests
- [ ] Player trading and contracts
- [ ] Transportation and vehicles

## Inventory checklist

Each topic links to the original evidence table. Review existing behaviour alongside planned extensions. Record whether Game Lab needs an editor, a test, both or neither for the use case.

### [Players and progression](SYSTEM_INVENTORY.md#players-and-progression)

- [ ] Character slots and saves
- [ ] Appearance and portraits
- [ ] Class and subclass choice
- [ ] Race and build templates
- [ ] Experience and level progression
- [ ] Perks and unlocking
- [ ] Fighter generation
- [ ] Skill bar and loadouts
- [ ] Skill acquisition and discovery
- [ ] Passive skills and capacity
- [ ] Proficiency and weighted rewards
- [ ] Health, stamina and mana

### [Movement and perception](SYSTEM_INVENTORY.md#movement-and-perception)

- [ ] Locomotion and posture
- [ ] Camera and clearance
- [ ] Target locking and facing
- [ ] Dodge techniques
- [ ] Jumping, landing and falls
- [ ] Load and mobility
- [ ] Terrain traversal and traction
- [ ] Swimming, diving and climbing
- [ ] Body contact and pushing
- [ ] Movement assistance
- [ ] Stealth and concealment
- [ ] Footsteps and surfaces
- [ ] Noise propagation
- [ ] Perception and investigation

### [Equipment and economy](SYSTEM_INVENTORY.md#equipment-and-economy)

- [ ] Backpack and equipment
- [ ] Individual item identity
- [ ] Weapons and damage data
- [ ] Equipment requirements
- [ ] Body armour and clothing
- [ ] Shields and item wear
- [ ] Equipment materials
- [ ] Protection by body part
- [ ] Penetration and shared armour reduction
- [ ] Sharpness and equipment traits
- [ ] Runes, crafting and enchantments
- [ ] Consumables and ammunition
- [ ] Loot containers and rewards
- [ ] Currencies and merchants
- [ ] Crafting and social statistics
- [ ] Lockpicking, theft and traps

### [Attacks and defence](SYSTEM_INVENTORY.md#attacks-and-defence)

- [ ] Attack input and contact
- [ ] Weapon stances and grips
- [ ] Block and damage reduction
- [ ] Parry and guard break
- [ ] Melee openings and finishers
- [ ] Ranged combat
- [ ] Impact and interruption
- [ ] Pushback and displacement
- [ ] Structural damage and recovery
- [ ] Action permissions and cancels
- [ ] Attack assistance and commitment
- [ ] Skill application rules
- [ ] Cooperative combat and combos

### [Magic, effects and conditions](SYSTEM_INVENTORY.md#magic-effects-and-conditions)

- [ ] Spell book and channeling
- [ ] Dimension Door
- [ ] Stasis
- [ ] Named ailments
- [ ] Timed combat effects
- [ ] Triggers and effect results
- [ ] Status instances and stacking
- [ ] Status interactions and removal
- [ ] Control recovery
- [ ] Condition evaluation
- [ ] Tags and matching

### [World and environment](SYSTEM_INVENTORY.md#world-and-environment)

- [ ] Sandbox and quest courtyard
- [ ] Seeded landscape generation
- [ ] Connected zones and biomes
- [ ] Route map, signs and discovery
- [ ] Streaming and world travel
- [ ] Caves and lighting
- [ ] Ground, water and vegetation rendering
- [ ] Weather and climate
- [ ] Surface types and properties
- [ ] Area occupancy and propagation
- [ ] Elemental transformations
- [ ] Environmental hazards and credit
- [ ] Interactive and breakable scenery
- [ ] World encounters and points of interest
- [ ] Sanctuaries and checkpoints

### [NPCs, encounters and quests](SYSTEM_INVENTORY.md#npcs-encounters-and-quests)

- [ ] Resident routines and settlements
- [ ] Tavern and shared interaction
- [ ] Conversation and voting
- [ ] Quest objectives and shared pickups
- [ ] Raider and combat practice
- [ ] Demon Imp and warband
- [ ] Boss encounters
- [ ] Blackpine Pass and enemy roster
- [ ] NPC decision profiles
- [ ] Choice scoring and commitment

### [Multiplayer and session state](SYSTEM_INVENTORY.md#multiplayer-and-session-state)

- [ ] Hosting and joining
- [ ] Movement and remote players
- [ ] Loading and party awareness
- [ ] Host migration
- [ ] Shared world persistence
- [ ] Party communication

### [Interface, presentation and accessibility](SYSTEM_INVENTORY.md#interface-presentation-and-accessibility)

- [ ] Menus, input and game state
- [ ] Character pages and HUD
- [ ] Display and rendering settings
- [ ] Effects and comfort controls
- [ ] Sound and music
- [ ] Character motion and clothing
- [ ] Wounds, death and feedback

### [Game Lab data and calculations](SYSTEM_INVENTORY.md#game-lab-data-and-calculations)

- [ ] Game Data workspace
- [ ] Definitions and properties
- [ ] Project library and identity
- [ ] Inheritance and overrides
- [ ] Local and reusable entries
- [ ] Draft changes and recovery
- [ ] Review and publication
- [ ] Reminders and prerequisites
- [ ] Game integration
- [ ] Stat ownership and grants
- [ ] Modification permissions
- [ ] Modifier targeting and scope
- [ ] Trait authoring and parameters
- [ ] Stat resolution and precision
- [ ] Dependencies and inspection
- [ ] Formula engine
- [ ] Stacking groups
- [ ] Duplicate grant handling
- [ ] Reusable calculation profiles

### [Animation, editors and Playtest](SYSTEM_INVENTORY.md#animation-editors-and-playtest)

- [ ] Original Combat Lab
- [ ] Great axe transition studies
- [ ] Action editing and playback
- [ ] Animation library and movesets
- [ ] Chains and pose comparison
- [ ] Combat configuration
- [ ] Training and sparring
- [ ] NPC testing and diagnostics
- [ ] Encounter editor
- [ ] Game Lab combat simulation
- [ ] Scenario comparison
- [ ] Environment and arena editor
- [ ] Movement editor and monitor
- [ ] Network simulation
- [ ] Model library and attachments
- [ ] Authoring navigation and consistency
- [ ] Visibility and search
- [ ] Content collaboration

### [Production and verification](SYSTEM_INVENTORY.md#production-and-verification)

- [ ] Asset sources and credits
- [ ] Project setup
- [ ] Build and distribution
- [ ] Character and armour production
- [ ] Weapons and animation production
- [ ] Creature and NPC production
- [ ] Settlement production
- [ ] Performance and rendering checks
- [ ] Automated and manual regression
