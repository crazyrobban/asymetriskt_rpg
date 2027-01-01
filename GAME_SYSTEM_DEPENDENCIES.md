# Game systems dependency review

31 December 2026 · [Checklist](GAME_SYSTEMS.md) · [Inventory and evidence](SYSTEM_INVENTORY.md) · [Game Lab steps](tools/game_lab/refinement_checklist.md#proposed-implementation-priorities) · [Main tasks at 8410ccf](https://github.com/crazyrobban/asymetriskt_rpg/blob/8410ccf6126c03088bd9d241c0d03fbf8196316a/TASKS.md)

**Next up is [Step 12B.2](tools/game_lab/refinement_checklist.md#save-matching-rules-as-a-reusable-selection).** Keep the [independent wording walkthrough](tools/game_lab/wording_audit.md#independent-walkthrough) open until a new tester has tried it. [Step 12B](tools/game_lab/README.md#stacking-groups-rpg-166) now combines active values and keeps target-specific settings separate. Finish 12B.2, 12C and the Phase 1–2 audit before moving to events and statuses. Defer surfaces until movement and effect handling can consume their data.

This is a proposed order for the 191 review entries at [beta daaa648](https://github.com/crazyrobban/asymetriskt_rpg/tree/daaa648fafe045b8579eb7e5f0765955ef332ea3). Related entries can share one implementation. The review leaves the team's task claims, completion states, numbered Lab steps and checklist approvals intact. Main and the beta are different snapshots. Compare their behaviour before integrating changes.

## Recommended sequence

| Order | Work to do | Evidence that the next step can use it |
| --- | --- | --- |
| 1 | Verify [data](#data) and [shared rules](#rules) already present through 12A.1. Start with IDs, source identity, grants, matching and calculation order. | One inherited grant matched by ID and tag counts once. Two independent copies remain distinct. An excluded match explains why. |
| 2 | Add [reusable stacking filters](tools/game_lab/refinement_checklist.md#save-matching-rules-as-a-reusable-selection) in 12B.2 and finish [12C](#groups) with example values. Then run the [Phase 1–2 audit](tools/game_lab/refinement_checklist.md#phase-1-and-2-audit). | The winner changes as values change. An unrelated stat stays unchanged. Record gaps by preview, publication and runtime support. |
| 3 | Extend [events and effects](#events) in Step 13, then [independent statuses](#state) in 14. | An immediate hit runs once. Two enemies can have different stack counts and timers. Removing one source reveals the correct remaining value. |
| 4 | Complete [trait parameters, passives, active skills](#build) and [equipment calculations](#items) in Steps 15–18. Reuse shared authoring and grant rules. | A designer assigns one reusable component with a local adjustment, resets it and removes the grant without changing the source. |
| 5 | Verify the [published item path](#g154) with a real game consumer. The plain axe test can start as soon as its inputs exist. | Erik can keep a normal axe and Frostbite. Only the intended item changes. Old saves and draft isolation hold. Check the same result with a peer before relying on it in co-op. |
| 6 | Extend [combat](#fight), [movement](#move) and [actors](#actors) in dependency order. Use the existing prototypes as fixtures. | The same rule works with recorded inputs, Playtest actors and a supported game encounter. |
| 7 | Extend [world state](#world), then [environmental interactions](#later) as needed. Keep [optional ideas](#ideas) unscheduled. | Contact, state changes and recovery work separately before combining them in a shared world. |

The [two-player quest](#quest) can run in parallel from the existing game. [Production](#support) and [test tools](#lab) follow the capabilities they support. Test each feature as it arrives. A full test platform, asset catalogue or interface redesign is never a prerequisite for a simple rule check.

### Which work can start independently?

The arrows show what each example uses. The numbered sequence above also reflects the agreed Lab work order.

```mermaid
flowchart TD
    data["Existing definitions and source IDs"] --> rules["Match sources and resolve values"]
    rules --> groups["12B and 12C with example inputs"]
    groups --> test["Compare real contributions"]
    data --> effects["13. Events and results"]
    effects --> status["14. Statuses per target"]
    status --> test
    data --> items["Published weapon IDs and owned copies"]
    items --> axe["Equip Frostbite alongside an ordinary axe"]
    status --> frost["Apply Chilled on contact"]
    axe --> frost
    move["Movement accepts a traction value"] --> ice["Ice changes footing"]
    surface["Surface contact, later"] --> ice
    surface --> wet["Apply Wet on entry"]
    status --> wet
```

<a id="first-decision-before-resuming-12b"></a>

## Matching and stacking in 12B

**What is being matched?** A definition can belong to several classifications. A single active contribution can have one primary combination rule in Step 12B. Keep that restriction local to stacking. It need not restrict tags, immunity checks, skill eligibility or AI.

| Question | Existing work to reuse | Remaining work and timing |
| --- | --- | --- |
| Does this definition qualify? | [Selections](game_data/selection_rules.gd) support IDs, inherited types, grouped tags, exclusions, conditions, numeric filters, priorities and limits. [Modifiers](game_data/modifier_targets.gd) own move slots and activation. | Reuse the local or named selection for skills, characters, weapons, armour and effects. Step 12B uses a distinct identity for each active grant. Add status instances with Step 14. |
| Which live values compete? | [Step 11](game_data/stat_calculation.gd) resolves stat arithmetic. [Step 12A](game_data/formula_math.gd) evaluates formulas. | **12B** compares eligible contributions to one stat on one target. Keep the source, effective value and information needed by the chosen method, such as application order. Select, combine and cap once. Preserve ungrouped behaviour. |
| Where does the comparison input come from? | [Current effects](game_data/character_stats.gd) already track some timed changes and repeat modes. | Use example contributions now. In **14**, let each status resolve its own stacks and expiry before handing a value to the same comparison. Preserve old effect data while testing the transition. |
| How do different systems reuse Hard Control? | Tags identify Frozen, Stunned and Petrified. A cleanse can check the same classification as immunity. | Step 14 owns consecutive applications, recovery windows and release per victim. A tag match or strongest-value calculation cannot remember how often Erik was stunned. |
| Is the target present and in range? | A definition filter can recognise eligible creatures. | Game code supplies actual occupants, distance and current state. Build spatial queries when a consumer needs them. A library search cannot provide live positions. |

**Worked test.** On one target, Chilled contributes 15%, 30%, 45%, then 30%. Frostbound stays at 40%. With strongest wins the result must be **40%, 40%, 45%, 40%**. When Chilled has three stacks it still contributes one 45% value. Run this with numbers in 12B and real reapplication and expiry in 14. A second target must stay unchanged. These values are test inputs.

**What to do first**

1. Keep the [selection tests](tests/game_lab_selections.gd) and [modifier checks](tests/game_lab_targets.gd) passing. In the 12B example, pass two independent grants of one definition to the group. Verify that multiple matching paths count each grant once.
2. Verify [Step 12B](tools/game_lab/refinement_checklist.md#configure-groups-in-game-lab) with the [stacking checks](tests/game_lab_stacking.gd). Keep the limit on selected values separate from the cap on combined strength. Leave repeat, overflow and expiry on the status.
3. For 12C, apply a calculation profile to Strength → damage and verify unchanged carrying capacity. At the audit, check locked modifiers, incomplete authoring controls, draft versus publication and the deferred team review of override priority. Update later phase dependencies from actual results.
4. Keep local effects promotable. Statuses, traits and skills created inline retain their own shared identities. Use per-assignment parameters for permitted differences. Review which existing timed effects should become statuses before migrating anything. Keep the current editor and saved content usable.

## Dependencies that can look circular

- **Skill and status.** Start with a skill referencing an immediate effect. The status owns persistent state. Once that exists, add an apply-status result. Validate references and guard against trigger loops without requiring every possible result up front.
- **Movement and surfaces.** First test braking using an input value. Later, ice supplies that value. A slow already applied through a stat must not be applied again as a terrain penalty. Test alternate sources and removal separately.
- **Playtest and game.** Exercise a shared calculation with example data first. Playtest supplies draft entities. The [game reader](game_data/game_rules.gd) consumes publication independently. Current support covers a bound great axe and selected Raider and Imp settings. Arbitrary published items still need a game-side path.
- **Saves and publication.** A stable definition ID identifies Frostbite. An instance ID identifies Erik's particular copy. A schema upgrade to a definition and a player loading a missing item are separate recovery cases.

## Main task dependencies

The main register has **19 of 28 open tasks** with all directly listed prerequisites marked Done. These are scheduling options. The layers below use the register's exact dependency fields. An item in a later row only waits for its own listed prerequisites. The team can prioritise the quest while Game Lab finishes the shared rules.

| Earliest layer | Open RPG task numbers and direct prerequisites |
| --- | --- |
| 1 | 05, 09, 13, 16, 17, 19, 21, 23, 29, 32, 35, 65, 74, 91, 92, 95, 121, 122, 123 have their direct prerequisites marked Done. |
| 2 | 10 needs 05 and 09. 20 needs 14 and 17. 93 needs 18 and 92. |
| 3 | 11 needs 10. 94 needs 14, 17 and 93. 103 needs 10 and 17. 109 needs 93. |
| 4 | 12 needs 11. 96 needs 09, 11, 91, 93, 94 and 95. |

**First quest.** Complete the courtyard (05) and verify independent players (09), then the gatekeeper (10), single key and gate (11), and two runs on separate computers (12). The host can resolve that key directly. A general inventory migration, status editor or streamed world adds no requirement to that test.

**Check these before scheduling related work**

- RPG-07 and 08 are marked Done with 05 open. RPG-22 is marked Done with 09 open. Recheck camera clearance, joining and host recovery on the actual courtyard. Preserve working behaviour while reconciling records.
- RPG-10 shares an objective with both players. RPG-103 excludes players beyond dialogue range. Confirm the rule for an absent player and late join before extending quest distribution.
- RPG-94 includes repair. The Lab proposes retiring wear in favour of character structural damage. Keep the current shield behaviour until the team resolves this. Compare block order and override priority separately.
- In-progress Lab claims on main include functionality already present on the beta. Verify the feature branch and completion check before creating replacement work.

## Reading the map

Each of the 191 checklist entries appears once below. The number is its position in the reviewed checklist, distinct from an RPG task ID or a Lab step. Follow linked numbers to the immediate capabilities used by the proposed test. The tests are recommendations, including for ideas. Each link points earlier in the map. Independent rows can proceed together. Only the relevant capability is needed, even when the linked row includes later extensions.

**Role** distinguishes foundations, shared mechanics, dependent features and specialist work. **Evidence** uses Game for existing main code or prototypes, Beta for Game Lab or Combat Lab Beta, and Tools for production resources. Existing evidence may cover just part of a row. Plan, Open and Idea mark proposals with no current behaviour recorded in the inventory. Earlier, Candidate and Optional refer to the 41 additional review topics. They can overlap working features. Future possibilities remain unscheduled unless chosen. See the [inventory](SYSTEM_INVENTORY.md#topics) for per-entry sources.

| Review area | Entries |
| --- | ---: |
| [Existing project and test foundations](#base) | 5 |
| [Shared definition and publication foundations](#data) | 9 |
| [Shared selection and calculation rules](#rules) | 9 |
| [Step 12B, Step 12C and the audit](#groups) | 2 |
| [Events and effect results](#events) | 5 |
| [Independent statuses and repeated applications](#state) | 8 |
| [Traits, skills and character building](#build) | 12 |
| [First co-op quest on main](#quest) | 14 |
| [Equipment data and a distinct published item](#items) | 12 |
| [Combat and magic integration](#fight) | 17 |
| [Movement, perception and input](#move) | 14 |
| [Actors, cooperation and encounters](#actors) | 15 |
| [World state, interaction and services](#world) | 20 |
| [Tools that follow their underlying rules](#lab) | 16 |
| [Dependent surfaces, environmental rules and crafting](#later) | 8 |
| [Production and presentation in parallel](#support) | 13 |
| [Optional ideas if selected](#ideas) | 12 |

<a name="base"></a>

## Existing project and test foundations

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g184"></a>**184** Project setup | Foundation | Tools | — | Keep the Godot 4.8 checkout, imports, menu and solo test scene reproducible. |
| <a name="g191"></a>**191** Automated and manual regression | Foundation | Tools + Beta | [184](#g184 "Project setup") | Run smoke and focused suites on the starting revision. Add one regression per new rule. Reserve the two-machine quest check for RPG-12. |
| <a name="g183"></a>**183** Asset sources and credits | Specialist | Tools | [184](#g184 "Project setup") | Check source, licence and import notes when an asset enters the project. |
| <a name="g190"></a>**190** Performance and rendering checks | Specialist | Tools | [184](#g184 "Project setup") | Record current frame times in a repeatable scene before expanding actor counts, visuals or network work. |
| <a name="g165"></a>**165** Original Combat Lab | Specialist | Game | [184](#g184 "Project setup") | Retain original Combat Lab scenarios for comparing movement and hit timing. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="data"></a>

## Shared definition and publication foundations

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g147"></a>**147** Definitions and properties | Foundation | Beta | [184](#g184 "Project setup") | Keep field types, defaults, bounds, units and reference targets independent of editor placement. |
| <a name="g148"></a>**148** Project library and identity | Foundation | Beta | [147](#g147 "Definitions and properties") | Resolve stable definition IDs across files and renames. Distinguish shared definitions from individual copies at runtime. |
| <a name="g9"></a>**9** Gameplay data migration | Foundation | Earlier | [148](#g148 "Project library and identity") | Round-trip an old definition twice. Preserve references, reject unknown future versions and keep a recoverable original. |
| <a name="g149"></a>**149** Inheritance and overrides | Foundation | Beta | [148](#g148 "Project library and identity") | Verify list inheritance and per-entry changes. Reset one inherited value without dropping other local changes. |
| <a name="g150"></a>**150** Local and reusable entries | Foundation | Beta | [149](#g149 "Inheritance and overrides") | Promote a local effect without firing it twice. Keep statuses, traits and skills independently identifiable even when created inline. |
| <a name="g151"></a>**151** Draft changes and recovery | Foundation | Beta | [148](#g148 "Project library and identity"), [9](#g9 "Gameplay data migration") | Save an incomplete draft, restart and restore a backup without altering published data. |
| <a name="g153"></a>**153** Reminders and prerequisites | Specialist | Beta | [148](#g148 "Project library and identity") | Keep simple shared reminders and typed missing references. Offer a link after creation. Defer private attribution. |
| <a name="g152"></a>**152** Review and publication | Foundation | Beta | [150](#g150 "Local and reusable entries"), [151](#g151 "Draft changes and recovery") | Validate a selection and its dependencies. Reject broken references, preserve the last good publication and demonstrate draft isolation. |
| <a name="g146"></a>**146** Game Data workspace | Specialist | Beta | [147](#g147 "Definitions and properties"), [148](#g148 "Project library and identity"), [151](#g151 "Draft changes and recovery") | Create, reopen and link a component from an empty category. Keep module-specific editors independent of the stored data. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="rules"></a>

## Shared selection and calculation rules

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g107"></a>**107** Tags and matching | Foundation | Beta | [148](#g148 "Project library and identity") | Use stable tags for classification. Test one inherited tag and one explicit exclusion. Check functional properties separately. |
| <a name="g155"></a>**155** Stat ownership and grants | Foundation | Beta | [149](#g149 "Inheritance and overrides") | Separate item values from owner values. Resolve universal, optional, granted and incompatible stats on one build. |
| <a name="g156"></a>**156** Modification permissions | Shared | Beta | [155](#g155 "Stat ownership and grants"), [152](#g152 "Review and publication") | Verify allowed and locked changes. Resolve the publication conflict during the audit. Retain invalid-link checks. |
| <a name="g157"></a>**157** Modifier targeting and scope | Shared | Beta | [107](#g107 "Tags and matching"), [155](#g155 "Stat ownership and grants") | Reuse the existing matcher for IDs, compatible descendants, slots, tag groups and exclusions. Return a reason for each match. |
| <a name="g106"></a>**106** Condition evaluation | Shared | Beta | [107](#g107 "Tags and matching"), [155](#g155 "Stat ownership and grants") | Check All, Any, None and property comparisons with absent inputs. Keep missing context distinct from false. |
| <a name="g163"></a>**163** Duplicate grant handling | Shared | Beta | [150](#g150 "Local and reusable entries"), [157](#g157 "Modifier targeting and scope") | Distinguish two paths to one grant from two independent items. Remove one source and verify what remains. |
| <a name="g159"></a>**159** Stat resolution and precision | Shared | Beta | [155](#g155 "Stat ownership and grants"), [157](#g157 "Modifier targeting and scope"), [106](#g106 "Condition evaluation") | Retain Step 11 order and separate gameplay rounding from display. Record override precedence for team review. |
| <a name="g161"></a>**161** Formula engine | Shared | Beta | [147](#g147 "Definitions and properties"), [159](#g159 "Stat resolution and precision") | Reuse the Step 12A evaluator. Check invalid inputs, units and a linked formula independently of any group. |
| <a name="g160"></a>**160** Dependencies and inspection | Shared | Beta | [148](#g148 "Project library and identity"), [159](#g159 "Stat resolution and precision") | Trace each result back to its source. Flag cycles and distinguish ignored, suppressed and invalid contributions. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="groups"></a>

## Step 12B, Step 12C and the audit

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g162"></a>**162** Stacking groups | Shared | Beta + Idea | [157](#g157 "Modifier targeting and scope"), [163](#g163 "Duplicate grant handling"), [159](#g159 "Stat resolution and precision"), [160](#g160 "Dependencies and inspection"), [161](#g161 "Formula engine") | Group effective values on one target and stat. Demonstrate automatic matches, exclusions, deterministic selection, combination and caps on example inputs. |
| <a name="g164"></a>**164** Reusable calculation profiles | Shared | Plan | [161](#g161 "Formula engine"), [162](#g162 "Stacking groups") | Reuse a standalone curve for one benefit and verify it on a 12B group. Change its curve without altering the input stat or unrelated benefits. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="events"></a>

## Events and effect results

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g23"></a>**23** Randomness and reproducibility | Shared | Candidate | [184](#g184 "Project setup") | Use a repeatable seed and record the rolls used by one combat trial. Keep cosmetic randomness separate. |
| <a name="g22"></a>**22** Simultaneous action resolution | Shared | Candidate | [148](#g148 "Project library and identity") | Identify source, target, occurrence and order for competing actions. Resolve one shared use once even on simultaneous hits. |
| <a name="g25"></a>**25** Gameplay event history | Shared | Candidate | [22](#g22 "Simultaneous action resolution") | Trace one hit from source through checks to applied result. Record ignored outcomes too. |
| <a name="g102"></a>**102** Triggers and effect results | Shared | Beta | [150](#g150 "Local and reusable entries"), [106](#g106 "Condition evaluation"), [157](#g157 "Modifier targeting and scope"), [159](#g159 "Stat resolution and precision"), [22](#g22 "Simultaneous action resolution") | Step 13. Validate trigger compatibility and execute an immediate result once. Add a status application result when 103 exists. |
| <a name="g101"></a>**101** Timed combat effects | Shared | Beta | [102](#g102 "Triggers and effect results") | Characterise existing timed effects. Preserve old records and define how ticks, expiry and cancellation transfer to status instances. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="state"></a>

## Independent statuses and repeated applications

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g103"></a>**103** Status instances and stacking | Shared | Beta | [101](#g101 "Timed combat effects"), [148](#g148 "Project library and identity"), [155](#g155 "Stat ownership and grants") | Step 14. Separate status identity from target, source, time and stack count. Apply, refresh and expire independently on two enemies. |
| <a name="g104"></a>**104** Status interactions and removal | Shared | Plan | [103](#g103 "Status instances and stacking"), [106](#g106 "Condition evaluation"), [107](#g107 "Tags and matching") | Dispel, consume or transform one status. Check immunity, exit and removal without mutating its definition. |
| <a name="g53"></a>**53** Health, stamina and mana | Shared | Game + Beta | [155](#g155 "Stat ownership and grants"), [159](#g159 "Stat resolution and precision") | Verify spending, recovery and caps for health, stamina and mana. Existing actors can supply fixtures earlier. |
| <a name="g1"></a>**1** Healing and recovery | Shared | Earlier | [102](#g102 "Triggers and effect results"), [53](#g53 "Health, stamina and mana") | Apply instant healing once and cap it at maximum health. Add reduced healing, periodic recovery and cleansing via 103–104. |
| <a name="g100"></a>**100** Named ailments | Dependent | Game | [103](#g103 "Status instances and stacking"), [104](#g104 "Status interactions and removal") | Compare a named ailment with existing Bleed or Trauma. Keep special behaviour until parity is demonstrated. |
| <a name="g93"></a>**93** Action permissions and cancels | Shared | Game | [184](#g184 "Project setup") | Define independent permissions for movement, attacks, defence and item use. Release locks safely after a cancelled action. |
| <a name="g105"></a>**105** Control recovery | Shared | Plan | [103](#g103 "Status instances and stacking"), [104](#g104 "Status interactions and removal"), [93](#g93 "Action permissions and cancels") | Test consecutive control durations and immunity per target. Restore input on interruption, expiry or loss of source. |
| <a name="g174"></a>**174** Game Lab combat simulation | Specialist | Beta | [103](#g103 "Status instances and stacking"), [25](#g25 "Gameplay event history"), [162](#g162 "Stacking groups") | Repeat the same timed rule on two targets, inspect both histories and restore the draft. Recheck the 12B comparison with real instances. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="build"></a>

## Traits, skills and character building

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g158"></a>**158** Trait authoring and parameters | Shared | Beta | [150](#g150 "Local and reusable entries"), [155](#g155 "Stat ownership and grants"), [157](#g157 "Modifier targeting and scope"), [106](#g106 "Condition evaluation") | Step 15. Expose a trait parameter per assignment. Change one item, reset it and check an unrelated item. |
| <a name="g51"></a>**51** Passive skills and capacity | Shared | Plan | [163](#g163 "Duplicate grant handling"), [158](#g158 "Trait authoring and parameters") | Step 16. Test capacity and permanent grants. Preserve old perk links and one parry reward through migration. |
| <a name="g52"></a>**52** Proficiency and weighted rewards | Shared | Beta | [148](#g148 "Project library and identity"), [23](#g23 "Randomness and reproducibility") | Check eligibility and weighted draws without replacement. Keep probability and proficiency thresholds in the reward rule. |
| <a name="g49"></a>**49** Skill bar and loadouts | Dependent | Game | [163](#g163 "Duplicate grant handling"), [53](#g53 "Health, stamina and mana") | Step 17. Distinguish learned, granted, equipped and temporarily blocked skills. Losing one source must leave other grants active. |
| <a name="g95"></a>**95** Skill application rules | Shared | Plan | [102](#g102 "Triggers and effect results"), [106](#g106 "Condition evaluation"), [23](#g23 "Randomness and reproducibility") | Check contact, qualifying damage, chance and charge use against a recorded hit. Repeat against a live strike at 84. |
| <a name="g42"></a>**42** Character slots and saves | Foundation | Game | [184](#g184 "Project setup") | Verify slot selection, legacy defaults and save isolation before adding new persistent actor or inventory state. |
| <a name="g44"></a>**44** Class and subclass choice | Dependent | Game | [42](#g42 "Character slots and saves") | Keep class and subclass choices stable through save and reload. Check the existing unlock boundary. |
| <a name="g45"></a>**45** Race and build templates | Dependent | Beta | [155](#g155 "Stat ownership and grants"), [148](#g148 "Project library and identity") | Resolve a race, class and stat set into one named build. Keep assigned traits and equipment references traceable. |
| <a name="g46"></a>**46** Experience and level progression | Dependent | Game | [42](#g42 "Character slots and saves") | Keep level thresholds and XP carryover through save and restart. Leave alternative learning paths optional. |
| <a name="g47"></a>**47** Perks and unlocking | Dependent | Game | [44](#g44 "Class and subclass choice"), [46](#g46 "Experience and level progression"), [51](#g51 "Passive skills and capacity") | RPG-35 uses level and XP gates. Reconcile the game's perk tree with passive skill identity before migrating rewards. |
| <a name="g50"></a>**50** Skill acquisition and discovery | Dependent | Idea | [49](#g49 "Skill bar and loadouts"), [52](#g52 "Proficiency and weighted rewards") | Try a learnt technique from a trainer and a pool. Verify repeated discovery cannot silently grant two copies. |
| <a name="g48"></a>**48** Fighter generation | Specialist | Beta | [45](#g45 "Race and build templates"), [52](#g52 "Proficiency and weighted rewards") | Reproduce a generated fighter from a seed, including its selected techniques. Add faction influence only when available. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="quest"></a>

## First co-op quest on main

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g139"></a>**139** Menus, input and game state | Specialist | Game | [184](#g184 "Project setup") | Check that opening a menu or dialogue returns control to the correct player. |
| <a name="g54"></a>**54** Locomotion and posture | Dependent | Game | [184](#g184 "Project setup") | Reuse the current character controller. Verify walking and turning before extending locomotion profiles. |
| <a name="g55"></a>**55** Camera and clearance | Dependent | Game | [54](#g54 "Locomotion and posture") | Verify per-player camera ownership and wall clearance. Defer optional steering profiles. |
| <a name="g133"></a>**133** Hosting and joining | Foundation | Game | [184](#g184 "Project setup") | Reuse the existing host, join and roster paths. A public directory can follow separately. |
| <a name="g134"></a>**134** Movement and remote players | Dependent | Game | [55](#g55 "Camera and clearance"), [133](#g133 "Hosting and joining") | Verify independent controls and replicated poses on two machines for RPG-09. Reconcile the open task with the existing prototype. |
| <a name="g108"></a>**108** Sandbox and quest courtyard | Specialist | Game | [184](#g184 "Project setup") | Build the RPG-05 courtyard with two safe spawns and one gate. Keep the gridded sandbox clear. |
| <a name="g8"></a>**8** Interaction ownership | Shared | Earlier | [133](#g133 "Hosting and joining") | Give the host one decision for a contested action. Release ownership on disconnect. Start with one shared pickup. |
| <a name="g126"></a>**126** Quest objectives and shared pickups | Dependent | Open | [108](#g108 "Sandbox and quest courtyard"), [134](#g134 "Movement and remote players"), [8](#g8 "Interaction ownership") | Accept one objective, resolve one key and open both gates. Repeat with the other collector. Follow RPG-10 → 11 → 12. |
| <a name="g125"></a>**125** Conversation and voting | Dependent | Game | [139](#g139 "Menus, input and game state"), [126](#g126 "Quest objectives and shared pickups") | Basic NPC conversations (RPG-17) can start now. Add RPG-103 voting after the shared quest works. |
| <a name="g19"></a>**19** Cooperative quest management | Dependent | Candidate | [125](#g125 "Conversation and voting"), [126](#g126 "Quest objectives and shared pickups") | Specify who receives an objective outside dialogue range and on late join. Check a lost key and a departing initiator. |
| <a name="g135"></a>**135** Loading and party awareness | Dependent | Game | [133](#g133 "Hosting and joining"), [134](#g134 "Movement and remote players") | Check that party readiness, loading and nameplates survive a destination change. |
| <a name="g136"></a>**136** Host migration | Dependent | Game | [133](#g133 "Hosting and joining") | Preserve existing host transfer. Test the next shared state added, including a handover mid-interaction when 8 is available. |
| <a name="g138"></a>**138** Party communication | Specialist | Open | [133](#g133 "Hosting and joining") | Deliver each party message once. This can ship separately from the quest. |
| <a name="g6"></a>**6** Cooperative communication | Specialist | Earlier | [134](#g134 "Movement and remote players") | Try one contextual ping tied to an actor or location. Verify the other player sees the intended target. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="items"></a>

## Equipment data and a distinct published item

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g70"></a>**70** Weapons and damage data | Dependent | Game + Beta | [149](#g149 "Inheritance and overrides"), [155](#g155 "Stat ownership and grants"), [159](#g159 "Stat resolution and precision") | Create a distinct Frostbite definition with an existing axe model and moveset. Compare damage with the ordinary axe. |
| <a name="g74"></a>**74** Equipment materials | Shared | Beta | [149](#g149 "Inheritance and overrides"), [155](#g155 "Stat ownership and grants") | Step 18. Reuse material values on armour and weapons. Test a Mithril adjustment without adding unrelated traits. |
| <a name="g69"></a>**69** Individual item identity | Foundation | Game | [148](#g148 "Project library and identity") | Distinguish a definition ID from each owned copy. Track owner, source and per-copy changes through drop and pickup. |
| <a name="g68"></a>**68** Backpack and equipment | Dependent | Game | [69](#g69 "Individual item identity"), [70](#g70 "Weapons and damage data") | Carry two axes at once. Switch equipment and drop one copy without replacing the other. |
| <a name="g21"></a>**21** Gameplay save migration | Foundation | Candidate | [42](#g42 "Character slots and saves"), [69](#g69 "Individual item identity") | Load an old inventory and handle an absent definition explicitly. Keep ownership and per-copy differences after conversion. |
| <a name="g154"></a>**154** Game integration | Foundation | Beta | [152](#g152 "Review and publication"), [68](#g68 "Backpack and equipment") | Resolve a published item by ID beyond the single bound axe. Equip it in the game and compare the same hit in Playtest. |
| <a name="g20"></a>**20** Multiplayer content compatibility | Foundation | Candidate | [133](#g133 "Hosting and joining"), [152](#g152 "Review and publication") | Compare the published content used by two clients. Make incompatible revisions visible before shared gameplay depends on them. |
| <a name="g71"></a>**71** Equipment requirements | Dependent | Game + Beta | [68](#g68 "Backpack and equipment"), [106](#g106 "Condition evaluation"), [155](#g155 "Stat ownership and grants") | Reject a failed requirement with a reason. Check both removal of a prerequisite and restoration. |
| <a name="g72"></a>**72** Body armour and clothing | Dependent | Game | [68](#g68 "Backpack and equipment"), [74](#g74 "Equipment materials") | Confirm that armour changes both appearance and effective stats. Restore both on unequip for RPG-16. |
| <a name="g77"></a>**77** Sharpness and equipment traits | Dependent | Plan | [70](#g70 "Weapons and damage data"), [158](#g158 "Trait authoring and parameters"), [95](#g95 "Skill application rules") | Expose sharpness and hit-dependent traits. Check that incompatible weapons ignore a sharpening bonus. |
| <a name="g79"></a>**79** Consumables and ammunition | Dependent | Beta + Game | [68](#g68 "Backpack and equipment"), [102](#g102 "Triggers and effect results") | Consume one item for one result. Preserve the count on failure. Add ammunition use for 89. |
| <a name="g140"></a>**140** Character pages and HUD | Specialist | Game | [49](#g49 "Skill bar and loadouts"), [53](#g53 "Health, stamina and mana"), [68](#g68 "Backpack and equipment") | Match the displayed gear, resources and cooldowns to the actual build after equipping and removing a grant. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="fight"></a>

## Combat and magic integration

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g85"></a>**85** Weapon stances and grips | Dependent | Game | [70](#g70 "Weapons and damage data") | Use the existing movements to verify which attacks remain available under each grip. |
| <a name="g84"></a>**84** Attack input and contact | Dependent | Game | [70](#g70 "Weapons and damage data"), [85](#g85 "Weapon stances and grips"), [22](#g22 "Simultaneous action resolution") | Emit one confirmed contact with source, target and location. Compare the ordinary axe with Frostbite when 154 is ready. |
| <a name="g75"></a>**75** Protection by body part | Shared | Beta | [72](#g72 "Body armour and clothing"), [84](#g84 "Attack input and contact") | Resolve mixed damage at the struck body part and show each protection contribution. |
| <a name="g86"></a>**86** Block and damage reduction | Shared | Game | [75](#g75 "Protection by body part"), [84](#g84 "Attack input and contact"), [53](#g53 "Health, stamina and mana") | Reproduce current armour then block. Compare block first using identical hits before changing the order. |
| <a name="g73"></a>**73** Shields and item wear | Dependent | Game | [68](#g68 "Backpack and equipment"), [86](#g86 "Block and damage reduction") | Preserve existing shield wear. Decide the role of repair alongside structural damage before replacing any saved values. |
| <a name="g76"></a>**76** Penetration and shared armour reduction | Shared | Plan | [75](#g75 "Protection by body part"), [103](#g103 "Status instances and stacking"), [162](#g162 "Stacking groups") | Resolve shared reduction stacks and caps before personal penetration. Test whether allies see the same remaining protection. |
| <a name="g90"></a>**90** Impact and interruption | Shared | Game + Beta | [84](#g84 "Attack input and contact"), [93](#g93 "Action permissions and cancels") | Determine stagger or interruption from impact and commitment. Check a resisted interruption. |
| <a name="g92"></a>**92** Structural damage and recovery | Shared | Plan + Idea | [90](#g90 "Impact and interruption"), [53](#g53 "Health, stamina and mana") | Test persistent instability, loss and recovery on the character. Check guard failure independently of equipment durability. |
| <a name="g87"></a>**87** Parry and guard break | Dependent | Game + Beta | [86](#g86 "Block and damage reduction"), [90](#g90 "Impact and interruption"), [95](#g95 "Skill application rules") | Resolve a parry window and a failed guard. Confirm the stamina reward fires once. |
| <a name="g88"></a>**88** Melee openings and finishers | Dependent | Game | [84](#g84 "Attack input and contact"), [104](#g104 "Status interactions and removal"), [95](#g95 "Skill application rules") | Consume one qualifying opening. Preserve existing helmet, bleed and party thresholds in comparison tests. |
| <a name="g89"></a>**89** Ranged combat | Dependent | Game | [79](#g79 "Consumables and ammunition"), [84](#g84 "Attack input and contact") | Prove aim, obstruction, one projectile contact and one spent round. The existing enemy shots provide examples. |
| <a name="g56"></a>**56** Target locking and facing | Dependent | Game | [54](#g54 "Locomotion and posture"), [55](#g55 "Camera and clearance") | Test target acquisition, facing and release on distance or death. |
| <a name="g94"></a>**94** Attack assistance and commitment | Dependent | Idea | [56](#g56 "Target locking and facing"), [84](#g84 "Attack input and contact"), [93](#g93 "Action permissions and cancels") | Check assisted turning and the last allowed cancellation on a moving target. |
| <a name="g96"></a>**96** Cooperative combat and combos | Dependent | Game + Beta | [88](#g88 "Melee openings and finishers"), [134](#g134 "Movement and remote players"), [22](#g22 "Simultaneous action resolution") | Two players exploit one opening. Award one consumption and explain setup and finisher credit. |
| <a name="g97"></a>**97** Spell book and channeling | Dependent | Game | [49](#g49 "Skill bar and loadouts"), [53](#g53 "Health, stamina and mana"), [93](#g93 "Action permissions and cancels") | Validate channel cost and interruption on a known spell before adding custom spells. |
| <a name="g98"></a>**98** Dimension Door | Specialist | Game | [97](#g97 "Spell book and channeling"), [54](#g54 "Locomotion and posture") | Verify safe arrival and paired travel. Retest both clients before allowing additional travellers. |
| <a name="g99"></a>**99** Stasis | Specialist | Game | [97](#g97 "Spell book and channeling"), [105](#g105 "Control recovery") | Preserve current Stasis immunity, pause and release behaviour when integrating shared control rules. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="move"></a>

## Movement, perception and input

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g57"></a>**57** Dodge techniques | Dependent | Game | [54](#g54 "Locomotion and posture"), [53](#g53 "Health, stamina and mana"), [93](#g93 "Action permissions and cancels") | Test dodge cost, invulnerability window and collision clearance for the three existing classes. |
| <a name="g58"></a>**58** Jumping, landing and falls | Dependent | Game | [54](#g54 "Locomotion and posture") | Verify landing, safe drops and fall thresholds before adding hazardous traversal. |
| <a name="g59"></a>**59** Load and mobility | Shared | Beta | [68](#g68 "Backpack and equipment"), [155](#g155 "Stat ownership and grants"), [54](#g54 "Locomotion and posture") | Compare carried mass with worn restriction. Preserve existing speed for gear without configured penalties. |
| <a name="g60"></a>**60** Terrain traversal and traction | Shared | Game | [54](#g54 "Locomotion and posture") | Test slope response, grip and braking using a supplied traction value. Keep the controller independent of surface definitions. |
| <a name="g62"></a>**62** Body contact and pushing | Shared | Game | [54](#g54 "Locomotion and posture") | Check contact with an actor, a wall and a narrow doorway before adding secondary impacts. |
| <a name="g91"></a>**91** Pushback and displacement | Shared | Game + Beta | [90](#g90 "Impact and interruption"), [62](#g62 "Body contact and pushing") | Apply one displacement, stop at a wall and test one secondary collision without double movement. |
| <a name="g63"></a>**63** Movement assistance | Specialist | Idea | [58](#g58 "Jumping, landing and falls"), [62](#g62 "Body contact and pushing") | Try an assisted step over a low obstacle and verify that explicit player input wins. |
| <a name="g143"></a>**143** Sound and music | Specialist | Game | [184](#g184 "Project setup") | Check existing sound and music levels. Add master volume without changing AI audibility. |
| <a name="g65"></a>**65** Footsteps and surfaces | Dependent | Game | [54](#g54 "Locomotion and posture"), [143](#g143 "Sound and music") | Preserve current pace and surface sound choices. Report a foot contact independently of the listener's audio volume. |
| <a name="g64"></a>**64** Stealth and concealment | Dependent | Game | [54](#g54 "Locomotion and posture"), [107](#g107 "Tags and matching") | Check posture, movement and concealment eligibility. Keep basic sneak detection available before wider sensing. |
| <a name="g66"></a>**66** Noise propagation | Shared | Idea | [65](#g65 "Footsteps and surfaces") | Test distance and obstruction from one gameplay sound. Muting playback must leave the hearing result unchanged. |
| <a name="g67"></a>**67** Perception and investigation | Shared | Game + Beta | [64](#g64 "Stealth and concealment"), [66](#g66 "Noise propagation") | Combine sight and hearing into detection, investigation and loss of contact. Retain the current pursuit baseline. |
| <a name="g5"></a>**5** Pathfinding | Shared | Earlier | [54](#g54 "Locomotion and posture"), [62](#g62 "Body contact and pushing") | Check a reachable path and a blocked route using existing Godot navigation or current steering where suitable. |
| <a name="g177"></a>**177** Movement editor and monitor | Specialist | Idea | [54](#g54 "Locomotion and posture"), [60](#g60 "Terrain traversal and traction") | Compare movement on two controlled slopes. Add collision, load and hearing diagnostics as those rules arrive. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="actors"></a>

## Actors, cooperation and encounters

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g3"></a>**3** Factions and relationships | Shared | Earlier | [148](#g148 "Project library and identity") | Distinguish a faction definition from an actor's current disposition. Start with one friendly and one hostile example. |
| <a name="g12"></a>**12** Relationships and hostility | Shared | Candidate | [3](#g3 "Factions and relationships"), [106](#g106 "Condition evaluation") | Check eligibility after a temporary alliance, charm or friendly-fire change. Restore the original relationship. |
| <a name="g131"></a>**131** NPC decision profiles | Dependent | Beta | [45](#g45 "Race and build templates"), [49](#g49 "Skill bar and loadouts") | Test a behaviour profile against a build's actual skills. Keep personality and equipment preferences distinguishable. |
| <a name="g132"></a>**132** Choice scoring and commitment | Shared | Plan + Idea | [131](#g131 "NPC decision profiles"), [67](#g67 "Perception and investigation"), [106](#g106 "Condition evaluation") | Filter unavailable actions, then compare priority and scores. Explain one rejected choice and one commitment. |
| <a name="g13"></a>**13** Threat and enemy attention | Dependent | Candidate | [12](#g12 "Relationships and hostility"), [132](#g132 "Choice scoring and commitment"), [25](#g25 "Gameplay event history") | Track attention changes from damage and healing. Test losing a target without relying on a global threat formula. |
| <a name="g127"></a>**127** Raider and combat practice | Specialist | Game | [84](#g84 "Attack input and contact"), [134](#g134 "Movement and remote players") | Use the existing shared raider to compare one hit, one defeat and one reset on both machines. |
| <a name="g7"></a>**7** Experience distribution | Shared | Earlier | [46](#g46 "Experience and level progression"), [22](#g22 "Simultaneous action resolution") | Award XP once per eligible defeat. Check a shared kill and a resurrected imp. |
| <a name="g128"></a>**128** Demon Imp and warband | Specialist | Game | [127](#g127 "Raider and combat practice"), [1](#g1 "Healing and recovery"), [7](#g7 "Experience distribution") | Check varied enemy roles, healing and resurrection without duplicate XP. Keep current solo practice as a baseline. |
| <a name="g10"></a>**10** Death, incapacitation and revival | Dependent | Candidate | [53](#g53 "Health, stamina and mana"), [93](#g93 "Action permissions and cancels"), [1](#g1 "Healing and recovery") | Define the zero-health transition, revival and whole-party defeat. Verify restored control after recovery. |
| <a name="g2"></a>**2** Rescue and assistance | Dependent | Earlier | [10](#g10 "Death, incapacitation and revival"), [62](#g62 "Body contact and pushing"), [8](#g8 "Interaction ownership") | Try assisting one downed ally. Release both players safely after cancellation or disconnection. |
| <a name="g16"></a>**16** Encounter management | Shared | Candidate | [22](#g22 "Simultaneous action resolution"), [7](#g7 "Experience distribution") | Track encounter start, contribution, end and reset. Verify a late participant and a departing source. |
| <a name="g129"></a>**129** Boss encounters | Specialist | Game | [16](#g16 "Encounter management"), [84](#g84 "Attack input and contact") | Retain the Cinder Trial retry path. Check phase transitions and one reward per completed fight. |
| <a name="g130"></a>**130** Blackpine Pass and enemy roster | Specialist | Game | [16](#g16 "Encounter management"), [132](#g132 "Choice scoring and commitment") | Compare Blackpine practice rounds and enemy roles before reusing them as road encounters. |
| <a name="g14"></a>**14** Summoning and controlled entities | Dependent | Candidate | [102](#g102 "Triggers and effect results"), [12](#g12 "Relationships and hostility"), [7](#g7 "Experience distribution") | Track the summoner and summoned actor separately. Check allegiance, dismissal and kill credit. Add per-item origin only for item summons. |
| <a name="g4"></a>**4** Companions | Dependent | Earlier | [5](#g5 "Pathfinding"), [7](#g7 "Experience distribution"), [12](#g12 "Relationships and hostility") | Check following, route recovery and independent XP for one companion. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="world"></a>

## World state, interaction and services

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g109"></a>**109** Seeded landscape generation | Dependent | Game | [184](#g184 "Project setup") | Revisit a known seed and verify stable site identities before recording changes. |
| <a name="g110"></a>**110** Connected zones and biomes | Dependent | Game | [109](#g109 "Seeded landscape generation") | Check transitions across two named areas and stable boundaries. |
| <a name="g111"></a>**111** Route map, signs and discovery | Dependent | Game | [110](#g110 "Connected zones and biomes") | Record visited destinations and redisplay only known markers on return. |
| <a name="g24"></a>**24** World state persistence | Foundation | Candidate | [110](#g110 "Connected zones and biomes") | Store a change against a stable zone and object ID. Revisit and reload without restoring destroyed scenery. |
| <a name="g112"></a>**112** Streaming and world travel | Dependent | Game | [110](#g110 "Connected zones and biomes"), [24](#g24 "World state persistence") | Unload and restore a neighbouring area. Keep one changed object and avoid duplicate spawns. |
| <a name="g113"></a>**113** Caves and lighting | Specialist | Game | [110](#g110 "Connected zones and biomes") | Check cave entry, light and the torch equipment trade-off in a known zone. |
| <a name="g114"></a>**114** Ground, water and vegetation rendering | Specialist | Game | [109](#g109 "Seeded landscape generation"), [190](#g190 "Performance and rendering checks") | Compare water, ground and vegetation presentation against a performance baseline. Keep rendered water independent of contact rules. |
| <a name="g120"></a>**120** Interactive and breakable scenery | Shared | Game | [24](#g24 "World state persistence"), [8](#g8 "Interaction ownership") | Open or break one persistent shared object. Revisit it. Add material reactions only after 118. |
| <a name="g80"></a>**80** Loot containers and rewards | Dependent | Game | [68](#g68 "Backpack and equipment"), [8](#g8 "Interaction ownership") | Give one player exclusive chest access and let another take the remainder. Verify last-item removal on close. |
| <a name="g123"></a>**123** Resident routines and settlements | Dependent | Game | [110](#g110 "Connected zones and biomes") | Check resident routes in an existing settlement. Add navigation checks with 5 for new dynamic obstacles. |
| <a name="g124"></a>**124** Tavern and shared interaction | Specialist | Game | [8](#g8 "Interaction ownership"), [133](#g133 "Hosting and joining") | Recheck occupied seats, personal mugs and a party order. Preserve existing host recovery. |
| <a name="g121"></a>**121** World encounters and points of interest | Dependent | Game | [110](#g110 "Connected zones and biomes"), [5](#g5 "Pathfinding"), [16](#g16 "Encounter management"), [24](#g24 "World state persistence") | Place a seeded site, patrol, pursue and return. Preserve cleared camps with 24. Add named minibosses after populations. |
| <a name="g122"></a>**122** Sanctuaries and checkpoints | Dependent | Game | [121](#g121 "World encounters and points of interest"), [68](#g68 "Backpack and equipment"), [123](#g123 "Resident routines and settlements") | Use basic NPC interaction (RPG-17) at a safe boundary. Stop pursuit there. Verify a discovered checkpoint and reconcile repair with 73 before extending services. |
| <a name="g137"></a>**137** Shared world persistence | Dependent | Game | [134](#g134 "Movement and remote players"), [126](#g126 "Quest objectives and shared pickups"), [112](#g112 "Streaming and world travel"), [121](#g121 "World encounters and points of interest"), [122](#g122 "Sanctuaries and checkpoints"), [111](#g111 "Route map, signs and discovery") | RPG-96. Share discoveries, loot, quests and enemies through split travel, return and late joining. Reject duplicate rewards. |
| <a name="g11"></a>**11** Time and world progression | Shared | Candidate | [24](#g24 "World state persistence") | Decide how elapsed time affects an unloaded zone. Check one timed change on return without requiring a world clock for combat. |
| <a name="g81"></a>**81** Currencies and merchants | Dependent | Game | [68](#g68 "Backpack and equipment"), [8](#g8 "Interaction ownership") | Verify a currency transfer and a purchase once. Integrate with 122 for sanctuary services. |
| <a name="g82"></a>**82** Crafting and social statistics | Dependent | Idea | [155](#g155 "Stat ownership and grants"), [3](#g3 "Factions and relationships") | Exercise one bargaining or faction-dependent value with a known build. Avoid a separate social calculation engine. |
| <a name="g83"></a>**83** Lockpicking, theft and traps | Specialist | Open | [8](#g8 "Interaction ownership"), [68](#g68 "Backpack and equipment") | Check a lock, a trap and an NPC item transfer (RPG-17) separately. Preserve the independent task prerequisites below. |
| <a name="g18"></a>**18** Crime and consequences | Dependent | Candidate | [83](#g83 "Lockpicking, theft and traps"), [12](#g12 "Relationships and hostility"), [67](#g67 "Perception and investigation") | Trace one witnessed theft to the owner, witness and response. Compare an unwitnessed theft. |
| <a name="g17"></a>**17** Knowledge and information | Dependent | Candidate | [42](#g42 "Character slots and saves"), [111](#g111 "Route map, signs and discovery") | Check personal versus shared discovery of one hidden location. Reuse the same ownership decision for knowledge rewards. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="lab"></a>

## Tools that follow their underlying rules

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g167"></a>**167** Action editing and playback | Specialist | Beta | [165](#g165 "Original Combat Lab") | Compare a phase edit with the original playback. Keep action timing portable between previews. |
| <a name="g168"></a>**168** Animation library and movesets | Specialist | Beta | [167](#g167 "Action editing and playback"), [148](#g148 "Project library and identity") | Resolve a shared motion and one weapon override. Verify that changing the override preserves the source clip. |
| <a name="g166"></a>**166** Great axe transition studies | Specialist | Game | [167](#g167 "Action editing and playback") | Compare a recorded great axe transition against playback before changing contact timing. |
| <a name="g169"></a>**169** Chains and pose comparison | Specialist | Beta | [168](#g168 "Animation library and movesets"), [95](#g95 "Skill application rules") | Validate one follow-up chain and show why the alternate branch was unavailable. |
| <a name="g170"></a>**170** Combat configuration | Specialist | Beta | [159](#g159 "Stat resolution and precision"), [84](#g84 "Attack input and contact") | Expose existing tuning values through the same rules as the tested strike. |
| <a name="g171"></a>**171** Training and sparring | Specialist | Beta | [170](#g170 "Combat configuration") | Reproduce a dummy hit and a knight response. Reset temporary overrides after the trial. |
| <a name="g172"></a>**172** NPC testing and diagnostics | Specialist | Beta | [132](#g132 "Choice scoring and commitment"), [25](#g25 "Gameplay event history") | Explain a chosen NPC action with its alternatives and observed inputs. |
| <a name="g173"></a>**173** Encounter editor | Specialist | Beta | [16](#g16 "Encounter management"), [171](#g171 "Training and sparring") | Recreate a group encounter with stable spawns, then verify its reset. |
| <a name="g175"></a>**175** Scenario comparison | Specialist | Plan + Idea | [23](#g23 "Randomness and reproducibility"), [25](#g25 "Gameplay event history") | Replay identical inputs and vary one rule. Explain the first changed event. |
| <a name="g28"></a>**28** Gameplay debugging | Specialist | Candidate | [25](#g25 "Gameplay event history"), [151](#g151 "Draft changes and recovery") | Inspect temporary state without editing published resources. Restore the original draft at exit. |
| <a name="g29"></a>**29** Automated gameplay scenarios | Specialist | Candidate | [175](#g175 "Scenario comparison"), [191](#g191 "Automated and manual regression") | Save a deterministic scenario with an expected outcome. Fail it on a deliberately changed result. |
| <a name="g176"></a>**176** Environment and arena editor | Specialist | Idea | [173](#g173 "Encounter editor") | Try an obstacle and spawn positions in a repeatable scene. Surface testing can use simple fixtures first. |
| <a name="g178"></a>**178** Network simulation | Specialist | Idea | [134](#g134 "Movement and remote players"), [136](#g136 "Host migration") | Reproduce lag, host loss and recovery on the same recorded inputs. Keep real two-client checks. |
| <a name="g180"></a>**180** Authoring navigation and consistency | Specialist | Beta | [146](#g146 "Game Data workspace"), [150](#g150 "Local and reusable entries") | Later, compare linked edits and reset across resource kinds. Keep the current review focused on behaviour. |
| <a name="g181"></a>**181** Visibility and search | Specialist | Beta | [146](#g146 "Game Data workspace"), [160](#g160 "Dependencies and inspection") | Find affected definitions by ID or property and distinguish editor filters from gameplay eligibility. |
| <a name="g182"></a>**182** Content collaboration | Specialist | Beta | [148](#g148 "Project library and identity"), [151](#g151 "Draft changes and recovery") | Verify shared changes and recovery across two checkouts. Defer private attribution until users can be identified. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="later"></a>

## Dependent surfaces, environmental rules and crafting

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g116"></a>**116** Surface types and properties | Dependent | Game | [147](#g147 "Definitions and properties"), [107](#g107 "Tags and matching"), [60](#g60 "Terrain traversal and traction") | Define ice and stone using reusable properties. Feed measured traction into the existing controller. Footstep selection alone is already available. |
| <a name="g117"></a>**117** Area occupancy and propagation | Shared | Plan | [116](#g116 "Surface types and properties"), [22](#g22 "Simultaneous action resolution") | Track entry, continued contact and exit for two occupants. Count each actor once across connected regions. |
| <a name="g118"></a>**118** Elemental transformations | Dependent | Plan | [117](#g117 "Area occupancy and propagation"), [102](#g102 "Triggers and effect results"), [106](#g106 "Condition evaluation") | Resolve water to ice and back, including competing fire and frost. Stop circular reactions and keep the result explainable. |
| <a name="g119"></a>**119** Environmental hazards and credit | Dependent | Plan | [117](#g117 "Area occupancy and propagation"), [103](#g103 "Status instances and stacking"), [104](#g104 "Status interactions and removal"), [12](#g12 "Relationships and hostility"), [22](#g22 "Simultaneous action resolution") | Apply Wet and test an electrified area on eligible occupants. Credit source and displacement once. Add propagation via 118 if needed. |
| <a name="g115"></a>**115** Weather and climate | Dependent | Game | [133](#g133 "Hosting and joining") | RPG-74 can synchronise visual weather independently. Later, use 118 for reactions and 11 for persistence across unloaded areas. |
| <a name="g61"></a>**61** Swimming, diving and climbing | Specialist | Idea | [58](#g58 "Jumping, landing and falls"), [60](#g60 "Terrain traversal and traction"), [117](#g117 "Area occupancy and propagation") | Check water entry, buoyancy and safe exit. Climbing on dry geometry can be tested independently with 58 and 62. |
| <a name="g15"></a>**15** World resources and gathering | Dependent | Candidate | [24](#g24 "World state persistence"), [68](#g68 "Backpack and equipment"), [74](#g74 "Equipment materials") | Harvest one material once. Test depletion on return. Add regrowth only after deciding elapsed time in 11. |
| <a name="g78"></a>**78** Runes, crafting and enchantments | Dependent | Idea + Plan | [69](#g69 "Individual item identity"), [74](#g74 "Equipment materials"), [158](#g158 "Trait authoring and parameters") | Apply a rune to one owned item using supplied materials. Verify transfer and removal. Gathering can come later. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="support"></a>

## Production and presentation in parallel

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g141"></a>**141** Display and rendering settings | Specialist | Game | [139](#g139 "Menus, input and game state") | Extend the existing resolution choices and verify a supported fallback. |
| <a name="g142"></a>**142** Effects and comfort controls | Specialist | Game | [55](#g55 "Camera and clearance"), [139](#g139 "Menus, input and game state") | Test camera shake and local comfort choices without changing hit results. |
| <a name="g26"></a>**26** Localization | Specialist | Candidate | [147](#g147 "Definitions and properties") | Try one formatted description with numbers, units and plural forms before adding many translations. |
| <a name="g27"></a>**27** Accessibility | Specialist | Candidate | [139](#g139 "Menus, input and game state") | Check readable feedback without sound or colour alone, including text scale. |
| <a name="g144"></a>**144** Character motion and clothing | Specialist | Game | [54](#g54 "Locomotion and posture") | Verify motion and clothing on an existing rig before integrating additional worn models. |
| <a name="g43"></a>**43** Appearance and portraits | Specialist | Game | [42](#g42 "Character slots and saves") | Keep appearance and portrait choices attached to the correct save. |
| <a name="g145"></a>**145** Wounds, death and feedback | Specialist | Game | [84](#g84 "Attack input and contact"), [142](#g142 "Effects and comfort controls") | Verify impact, death and local gore settings without changing damage or the shared defeat result. |
| <a name="g185"></a>**185** Build and distribution | Specialist | Open | [184](#g184 "Project setup") | Package both target platforms and run a clean launch check without export credentials. |
| <a name="g186"></a>**186** Character and armour production | Specialist | Tools | [183](#g183 "Asset sources and credits") | Check a fitted garment and portrait against a known character rig. |
| <a name="g187"></a>**187** Weapons and animation production | Specialist | Tools | [183](#g183 "Asset sources and credits") | Check a weapon model, grip references and animation source together. |
| <a name="g179"></a>**179** Model library and attachments | Specialist | Plan | [148](#g148 "Project library and identity"), [187](#g187 "Weapons and animation production") | Map one model ID to compatible attachment points. Keep an inherited grip and a per-item adjustment distinct. |
| <a name="g188"></a>**188** Creature and NPC production | Specialist | Tools | [183](#g183 "Asset sources and credits") | Verify an enemy rig, portrait and contact frames before adding an actor to a trial. |
| <a name="g189"></a>**189** Settlement production | Specialist | Tools | [183](#g183 "Asset sources and credits") | Check a building, prop and resident placement against the target scene. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)

<a name="ideas"></a>

## Optional ideas if selected

| ID and capability | Role | Evidence | Needs | Next use or check |
| --- | --- | --- | --- | --- |
| <a name="g30"></a>**30** Hunger, thirst and fatigue | Dependent | Optional | [53](#g53 "Health, stamina and mana"), [11](#g11 "Time and world progression") | Check elapsed needs and recovery over a rest interval. |
| <a name="g31"></a>**31** Temperature and exposure | Dependent | Optional | [115](#g115 "Weather and climate"), [103](#g103 "Status instances and stacking") | Try one exposure threshold with a reversible status. |
| <a name="g32"></a>**32** Disease and long-term injuries | Dependent | Optional | [104](#g104 "Status interactions and removal"), [21](#g21 "Gameplay save migration") | Keep an injury through a save and remove it with a treatment. |
| <a name="g33"></a>**33** Mounts and mounted combat | Specialist | Optional | [54](#g54 "Locomotion and posture"), [62](#g62 "Body contact and pushing"), [84](#g84 "Attack input and contact") | Check rider control, dismount clearance and one mounted strike. |
| <a name="g34"></a>**34** Housing and construction | Specialist | Optional | [24](#g24 "World state persistence"), [68](#g68 "Backpack and equipment") | Consume supplies once and restore a placed structure on return. |
| <a name="g35"></a>**35** Camping and resting | Dependent | Optional | [11](#g11 "Time and world progression"), [1](#g1 "Healing and recovery") | Resolve elapsed rest and recovery for one party. |
| <a name="g36"></a>**36** Dynamic world events | Dependent | Optional | [11](#g11 "Time and world progression"), [121](#g121 "World encounters and points of interest") | Start one scheduled event and retain its outcome on return. |
| <a name="g37"></a>**37** NPC memory and relationships | Dependent | Optional | [12](#g12 "Relationships and hostility"), [24](#g24 "World state persistence") | Remember one witnessed decision and revisit the NPC. |
| <a name="g38"></a>**38** Destructible terrain | Specialist | Optional | [24](#g24 "World state persistence"), [5](#g5 "Pathfinding") | Change collision, update route availability and restore the changed ground. |
| <a name="g39"></a>**39** Procedurally generated quests | Dependent | Optional | [19](#g19 "Cooperative quest management"), [109](#g109 "Seeded landscape generation") | Generate a reachable objective and verify that both players can finish it. |
| <a name="g40"></a>**40** Player trading and contracts | Dependent | Optional | [8](#g8 "Interaction ownership"), [69](#g69 "Individual item identity"), [81](#g81 "Currencies and merchants") | Exchange two offers atomically and abort safely on disconnect. |
| <a name="g41"></a>**41** Transportation and vehicles | Specialist | Optional | [54](#g54 "Locomotion and posture"), [62](#g62 "Body contact and pushing") | Test boarding, independent vehicle control and safe exit. |

[Map index](#reading-the-map) · [Recommended sequence](#recommended-sequence)
