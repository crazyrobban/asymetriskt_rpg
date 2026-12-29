# Combat Lab Beta · Actions, Combos, Config and Playtest

Run [combat_lab_beta.tscn](combat_lab_beta.tscn) with F6 in Godot 4.8 or launch from the repository root.

```sh
godot --path . tools/combat_lab_beta/combat_lab_beta.tscn
```

[View the Actions editor](../../docs/screenshots/combat-lab-beta.png)

Choose a great axe action on the left. Drag the stage to orbit, scroll to zoom, and turn on **Axe trail** to inspect the full swing. The inspector scrolls independently. Click a heading to collapse it. Switch to **Combos** to watch the heavy chain. Your Actions draft and playback position stay in place. Open **Config** to tune the great axe or change shared rules. Use **Playtest** to try those changes against the training dummy or a game NPC.

## Spar with the knight (RPG-133)

Open **Playtest → Sparring** or run `godot --path . tools/combat_lab_beta/combat_lab_beta.tscn -- --sparring`. Press **P** to fight, **Tab** to lock on, and **Esc** to pause and release the pointer.

[Match setup](../../docs/screenshots/beta-sparring.png) · [Player](../../docs/screenshots/beta-sparring-player.png) · [Live match](../../docs/screenshots/beta-sparring-live.png) · [Defence](../../docs/screenshots/beta-sparring-defence.png) · [Sword moves](../../docs/screenshots/beta-sparring-sword.png)

- **Player** sets the Warrior's weapon, outfit, health and stamina across playable modes. Outfits are cosmetic. Use Test settings for armour reduction and carried weight.
- **Opponent → Setup** sets the knight's equipment, health, starting gap, preferred distance, footwork speed and random seed. Both fighters start with 150 HP. A knockout leaves the result on screen until you restart. Player and knight health limits can be toggled independently.
- **Attacks** changes pressure, reaction delay, time between swings, retreat chance and move weights. Increase one weight to make that opener more likely. Give it zero weight to disable it. At least one opener must stay available.
- **Defence** controls how often the knight notices your weapon, how accurately it reads the direction and how quickly it can respond. Try raising the chance to parry, then cancel an axe swing to see whether you can fool the knight.
- **Behaviour** shows both actions, distance, the knight's current read, reaction and rest timers, damage and the latest 160 events. **R** resets the round and its random streams. Keep the same seed and repeat your inputs to compare changes.

The original active knight uses the great axe. The beta inherits its decision loop, visual perception, defensive timing, combos and contact resolution. **Greatsword** is a beta extension for either fighter using the original drill's sweep and overhead curves with the game's sword contact trace. Left click sweeps and **F** or **W + click** strikes overhead. The sword uses the light and overhead sparring damage values and has no axe follow-ups. The knight still reads visual cues calibrated for an axe. It has no separate stamina pool.

### Gameplay camera and movement

[Gameplay](../../docs/screenshots/beta-game-camera.png) is the default in Sparring, NPC testing and Encounter. The Training dummy opens in Orbit. Each tab remembers your camera selection for the session.

Gameplay uses the Player scene, shoulder arm, camera clearance, target lock and game movement code. Combat inputs, hit timing, stamina and the directional dodge remain with the lab. Press **P** to capture the mouse. Move the mouse to look around, use **WASD** relative to the camera, hold **Shift** to sprint, **V** to toggle walking and **C** to sneak. Double-tap **A** or **D** to dodge sideways. **Tab** locks onto the active combatant and middle click unlocks. **Esc** pauses and restores the cursor. **B** cycles cameras. Orbit and Top down keep the lab's opponent-facing movement. The game and original lab files are unchanged.

## Practise against the training dummy (RPG-131)

Run `godot --path . tools/combat_lab_beta/combat_lab_beta.tscn -- --playtest` or click **Playtest**. The arena uses a private copy of your current Actions and Config draft, including unsaved edits. Returning after a draft edit starts a fresh round. Playtest overrides last for this session only.

1. Click inside the arena for a light attack or press **F** for a heavy attack. Use **WASD** to move. Hold **W** or **S** while clicking for an overhead attack or bash. Press **Q** for an underhand attack.
2. Select the dummy's great axe or great sword, move and direction. Changing the move picks a suggested distance. Adjust the starting gap to test reach. Choose **Repeat action**, **Random actions** or **On command**. **T** triggers a swing and switches a passive dummy to On command.
3. Try **0.5×** while learning. Watch the cue. When it says **Parry now**, hold **A**, **D** or **W** as shown and right-click. Right-click again after a successful parry to kick. To dodge, hold a direction and press **Space**.
4. **P** pauses or starts the round. **Right arrow** advances one simulation tick. **R** restores positions and resources and clears effects and stats while keeping test settings. **H** pauses and opens the controls. **B** switches camera. Middle-drag to orbit and scroll to zoom.

The player uses the great axe controller. The dummy uses five animated drills with a timed hit, a facing check and a reach check. Its optional movement closes the gap or returns it to its starting point. Random drills repeat the same sequence after a reset so you can compare changes. This is a timing exercise with fixed example damage values for the dummy.

### Shared test settings

- **Speed** changes the whole arena clock, including effect timers. Use the other sliders to slow one fighter's movement or actions independently.
- **Damage** multiplies damage dealt and received for direct hits. Armour reduces what gets through to the dummy. The optional critical hit test boosts every fifth hit by half.
- **Weight** models carried gear. At capacity, walking speed drops by half, dodge distance drops by 30% and attack stamina cost rises by 25%. Swing speed stays the same.
- **Effects** lets you preview a timed effect, then apply or remove it on either fighter. A bleed of 5 points per second for 10 seconds at 100% magnitude and two stacks deals 100 points. The first tick comes after one full interval. Incomplete intervals add no damage. Applying the same effect again replaces it and restarts the timer.
- **Debug** controls unlimited resources and visual guides. Both fighters start with unlimited health. Turn it off on the left for the dummy or in Debug for the player. Disable unlimited player stamina to test stamina drain or running out of stamina.
- **Stats** tracks the round, including damage over time and stamina costs even when resources are unlimited. **Reset group** restores the selected group. Resetting Effects also removes active effects.

[Training dummy](../../docs/screenshots/beta-playtest.png) · [Controls](../../docs/screenshots/beta-playtest-controls.png) · [Effects](../../docs/screenshots/beta-playtest-effects.png) · [Full screen](../../docs/screenshots/beta-playtest-full.png) · [Round stats](../../docs/screenshots/beta-playtest-stats.png)

## Test an NPC (RPG-132)

Open **Playtest → NPC testing** or run `godot --path . tools/combat_lab_beta/combat_lab_beta.tscn -- --npc-testing`.

Use the category, type and name filters together. **Edit in Config** opens the selected character. Come back to Playtest to try your unsaved changes in a new round. The combat flag sorts the library. Each character keeps the abilities of its game script.

### Three tests to try

1. **Detection and pursuit**. Choose Raider, Active and Unaware. Set the gap to 7 m and enable sneaking before pressing **P**. With default settings the Raider stays idle. Press **C** to stop sneaking during the round and watch it detect the player, chase, swing and recover. **Alerted** starts in pursuit. **T** alerts an idle enemy.
2. **One swing at a time**. Choose Stationary and On command. Set the Raider 1.25 m away and press **T**. Repeat from 1.8 m to see the attack miss. Choose In range for automatic attacks or Disabled to test your own hits. The Raider has a mace swing and the Demon Imp has a hatchet swing. Those are their current game attacks.
3. **Civilian reactions**. Choose Non-combat and search for Town guard. Approach from the front to see the guard greet you. Try Crow and press **T** to approach or back away. Wait for the crow to return. You can also walk with **WASD**. Test a swing against a resident to see whether the game responds. The current civilians have no damage or retaliation logic.

### Behaviour monitor and event history

The monitor shows the last two states, distance, target and attack timer. Match its colours to the rings on the floor. Mint shows detection range, gold marks the distance at which an attack starts, and red shows how far a hit can reach. The enemy also checks facing at impact. Detection range can shrink when you sneak. An enemy already chasing you can keep pursuing outside the ring.

**Behaviour** and **Test settings** share the right panel. The latest 160 events stay available while you change speed, damage, weight or effects. Timestamps use simulation time. **Clear** empties only the event history. **Reset NPC** replaces the subject while keeping the player, timer, stats and history. **R** resets the whole round. Choosing a different NPC, mode, attack behaviour, starting awareness or gap also starts a fresh test.

### What the lab simulates

The original Raider and Demon Imp scenes run their own detection, pursuit, attack, hit reaction and recovery code. Try swinging a great axe at a moving Imp from about 2 m away to see whether it backsteps. The arena bridges the lab player's attacks, timed parry, dodge and temporary damage settings to those scenes. Stationary mode restricts movement and optionally starts a swing on command. The arena remains a flat, single-NPC test.

North Road residents use their actual jobs and greetings. Travelling roles follow a short sample route in Active mode. Tavern NPCs use their own motion routines, and the crow responds to the player's distance from its feeding spot. The lab supplies a simple contact volume for non-combat characters and records contact without assigning combat stats. Streets, work sites, other residents and quest logic are outside this test.

[NPC setup](../../docs/screenshots/beta-playtest-npc.png) · [Active Imp](../../docs/screenshots/beta-npc-live.png) · [Stationary Raider](../../docs/screenshots/beta-npc-stationary.png) · [Town guard](../../docs/screenshots/beta-npc-greeting.png) · [Shared settings](../../docs/screenshots/beta-npc-settings.png)

### Encounter

Open [**Playtest → Encounter**](../../docs/screenshots/beta-playtest-encounter.png) or run `godot --path . tools/combat_lab_beta/combat_lab_beta.tscn -- --encounter`. Start with two Raiders and an Imp. Each enemy uses its existing game AI and your current Config values. They can all attack at once.

- **Groups** lets you add up to eight enemies. Use **+** and **−** for quantity and **×** to remove a group. Active enemies pursue you when they detect you. Stationary enemies hold their starting positions and can swing when you get close.
- **Formation** sets the starting positions. Try Front for a line, Spread for a wider arc, Surround for a ring, Flanking for two sides or Random for a scattered group. Distance sets the depth of the line or the approximate radius. **Shuffle** changes a random layout. **Reset** repeats it. Editing the setup or switching playtest modes starts a fresh round.
- Press **P** to play. In Gameplay, **Tab** or **T** cycles targets and middle click unlocks. In Orbit and Top down, **T** changes which enemy you face. Blade swings stop on the first enemy hit. Bash and kick use the current target. Turn off unlimited player health under **Player** to test survival.
- **Behaviour** shows [group activity and damage](../../docs/screenshots/beta-encounter-live.png). Pause with **Esc** and click an enemy number or use the menu above the monitor for [individual health, timing and history](../../docs/screenshots/beta-encounter-member.png). Inspecting an enemy leaves your combat target unchanged.
- The enemy health bar combines all living enemies. Test settings and effects targeting **Group** apply to each living enemy. Healing never brings back a defeated enemy.

## Explore Config (RPG-127)

Run `godot --path . tools/combat_lab_beta/combat_lab_beta.tscn -- --config` to start here. Choose a topic on the left and hover over a row or select it to read the guide on the right.

**Active** settings affect the beta preview or cost calculator. **Local** NPC fields are saved for lab use. **Inherited** shows where an attack takes a value from the weapon. **Example** marks a design idea. The example numbers and effects stay out of your presets and the game.

- [General](../../docs/screenshots/beta-config-general.png) shares the input buffer and step distance with Actions. Try a longer buffer to accept an earlier button press near the end of recovery.
- [Weapons](../../docs/screenshots/beta-config-weapons.png) sets the great axe’s base properties. Sword and Great sword are prototypes with editable stamina costs. Expand [Weapon moveset](../../docs/screenshots/beta-config-moveset.png) to see six great axe actions. **View action** opens the selected animation. The list is read-only. A sword might later support a thrust that a character can learn and equip.
- [Attacks & skills](../../docs/screenshots/beta-config.png) opens on Heavy attack. Tune damage, stamina and physical effects. Status effects, combo effects and hit conditions are examples. Use **View action** to work on timing.
- [Status effects](../../docs/screenshots/beta-config-status.png) describes how an effect could start, what another hit might do and how the effect could end.
- [Combat rules](../../docs/screenshots/beta-config-rules.png) shares cancellation, parry and dodge settings with Actions. Read across a row to choose which actions can interrupt that attack. **Off** means a global permission blocks the switch. Turn it back on in **Global permissions** to use the individual settings again. Set the timing under **Actions → Cancellation**.

Actions and Config share one draft. **Save changes** stores pending edits from both tabs in your local beta settings. **Cancel** restores both tabs. Try clearing Heavy attack → Parry in Combat rules, then switch to Actions and inspect the parry bar. Cancel to recover the previous window.

## NPCs and stamina (RPG-130)

[Open the NPC library](../../docs/screenshots/beta-npc-library.png) under Config. Select **Combat** and **Demon** to find [Demon Imp](../../docs/screenshots/beta-npc-combat.png). The capability filter, type and search apply together. Search matches names, roles and factions. Select **All types** to remove a type restriction.

- Unique characters include Astrid, four tavern regulars and Maren. Repeated settlement jobs and crows have a single template per role. This is a curated library. Register new scenes and jobs in [npc_catalog.gd](npc_catalog.gd).
- Changing Combat capable updates the filter immediately. A character can disappear from the results if the new value no longer matches. Unchecking the flag hides combat settings while preserving their values. Checking it on a civilian cannot supply missing AI or combat animations.
- Raider and Demon Imp pull their starting stats from the game scenes and scripts. Faction and disposition are lab labels. Save changes stores local overrides with the current preset. The Playtest NPC browser reads your draft. Game scenes and AI stay unchanged.

### Compare stamina costs

1. Set the pool, regeneration, delay and tired warning under [General → Stamina](../../docs/screenshots/beta-stamina-general.png). The starting pool, rate and delay come from the player stamina script.
2. Select a weapon in Weapons or Attacks & skills. Both pages remember the same weapon. Sword and Great sword support [cost experiments](../../docs/screenshots/beta-sword-cost.png). Actions and Combos still use the great axe.
3. Try a weapon cost of 150% and a [Heavy attack base cost of 20](../../docs/screenshots/beta-stamina-attack.png). A hit spends 30 points. A miss fee of 7 raises the total to 37. An early cancel with a fee of 3 costs 8 after the first 5 points. This is an estimate for cancelling after the first payment.
4. Scrub the [Actions timeline](../../docs/screenshots/beta-stamina-preview.png). Gold markers show individual payments. The green bar shows free energy, gold shows the amount reserved and the dark portion shows what has been used. Each clip starts with full stamina. The first stage charges one sixth, the second brings spending to half, and the third pays the rest. The miss fee is added when the hit window closes. Regeneration starts after the delay measured from the hit or miss. Running low warns you without stopping the animation.

## Tune a great axe hit (RPG-128)

Choose **Heavy attack** in Actions. Switch to Config, change a slider, then return to the Actions tab to try the draft before saving. Use the reset button beside a slider for its default or **Reset section** for the current group. The result above the attack settings updates as you edit.

1. In **Weapons**, change Base damage to 120. Under **Attacks & skills → Heavy attack → Damage**, try 150%. The dummy readout shows 180 damage on a hit and zero on a miss. Damage is a calculation for a single hit. The dummy has no running health total.
2. In Actions, set Preview setup → dummy distance to 2.7 m. Compare the default 121.6 cm reach with 165 cm. Reach changes the axe length used for the visible swing and collision test. The fighter’s arms and **Step forward** also affect how far the attack reaches. Light and heavy attacks share the step distance.
3. Try Attack speed at 150%. A 300 ms phase now takes 200 ms. Handling further adjusts preparation and windup. Both apply to the four axe swings. The original phase settings, special holds, grip changes, bash, kick and playback rate stay independent.
4. Open [Physical effects](../../docs/screenshots/beta-config-impact.png). Knockback uses the weapon’s base push multiplied by the attack percentage and the weight relative to 8.5 kg. The kick ignores weight. Stagger is the duration of a visible recoil on the dummy. A short clip can end before a long reaction finishes.
5. Increase **General → Impact feedback → Hitstop** to 100 ms and set Heavy attack’s hitstop to 150%. [Watch the impact](../../docs/screenshots/beta-action-impact.png) at normal playback speed. The pose pauses for 150 ms on contact. The frame counter and timeline count animation frames, so stepping skips the pause.

The preview uses a simplified impact model for comparisons. The game, stable lab and Combos demonstration keep their own rules. Older beta presets load the new fields at their defaults.

## Inspect the heavy chain (RPG-126)

[Action design](../../docs/screenshots/beta-transitions.png) · [Chain builder](../../docs/screenshots/beta-combos.png) · [Attack view](../../docs/screenshots/beta-combo-attack.png)

To open the prototype directly, run `godot --path . tools/combat_lab_beta/combat_lab_beta.tscn -- --combos`.

The demo uses a separate rig with the lab defaults and a target two metres away. It requests a follow-up when the input window opens. The heavy attack leaves the axe low, the underhand lifts it again, and a hit lets the fighter finish with a grounded overhead chop.

### Action design

Combos opens in **Action design**. Choose **Heavy attack** to study the change into Underhand, or **Underhand** for the [lift into Overhead](../../docs/screenshots/beta-transition-overhead.png). Each clip starts at half speed and includes both hits. Select a topic on the right for a design principle and something to check in that swing.

- **Last pose** and **First pose** pause on consecutive frames. Step between them to check the hands, feet and weapon. **Full screen** opens the linked cameras.
- The mint and blue trail follows the axe tip through each attack. Drag on the timeline to scrub. White dots are hits, the gold line separates the poses and the white line marks the current frame. The graph shows the distance the tip travels between frames multiplied by 60, in metres per second of animation. Playback speed does not change it.
- **Unlinked poses** compares the end of Heavy with the windup of a separate [Overhead](../../docs/screenshots/beta-study-overhead.png) or [same-side Heavy](../../docs/screenshots/beta-study-heavy.png). The two fighters share a position for comparison. These studies have no transition to replay.
- The guidance describes how to design a transition. It does not change the animation or author a blend.

### Chain builder for gameplay design

Switch to **Chain builder** to watch the full chain and explore the example order, follow-ups and bonuses. Each subtab keeps its own playback speed while the beta is running.

- Click an attack card to pause on contact. Select a diamond to pause where one attack becomes the next.
- Drag along the timeline or use the same playback controls as Actions. White dots mark hits. Green bars show when you can request the next attack. The coloured line below a card follows playback while the outlined card or diamond stays selected for inspection.
- The other chains, compatibility examples, transition controls, damage and bonuses illustrate a possible design. They have no effect on gameplay or saved settings.

### Design and compare transitions

Open the [Combo design guide](../../docs/screenshots/beta-combo-guide.png) from the Combos header. It walks through the weapon path, momentum, body rotation, grip, footwork and the difference between hitting and missing. It also explains why repeating a heavy attack from the same side needs a return movement. The compatibility notes are design guidance. The lab does not automatically grade animations.

In Chain builder, select either diamond and choose [Expand](../../docs/screenshots/beta-combo-expanded.png) to read about that transition alongside playback. Choose **Full screen** from either layout, or **Compare poses** in the guide, to inspect the two real transitions in the heavy chain.

- [Side by side](../../docs/screenshots/beta-combo-compare.png) starts with the last pose drawn by the outgoing swing and the first pose drawn by the next one. Use the frame gap menu to look up to 23 frames apart. Drag either view to turn both cameras or scroll to zoom.
- [Overlay](../../docs/screenshots/beta-combo-overlay.png) shows the later pose in gold. Both views use the same camera and floor position so you can check whether a planted foot slides.
- **Play at ¼×** loops just the transition. Space switches between this loop and the paired poses. Escape returns to the previous view. The main preview keeps its place while you read or compare.

## Edit any Actions section

Choose an action, then choose **Expand** or **Full screen** directly beside a section. The menu beside the action name lets you switch sections while you edit. Only applicable sections appear. In [Expanded view](../../docs/screenshots/beta-animation-split.png), drag the vertical divider to resize the stage. **Full screen** pauses the preview and shows a larger chart. Click the chart to pick a frame, then choose **Expanded** to see the pose. **Compact** returns to the sidebar with your edits still pending.

- [Animation](../../docs/screenshots/beta-animation.png) shows six phase durations for light, heavy, overhead and underhand attacks. The sliders and numeric fields set the authored timing. The measured column shows the frames you actually see, including a heavy pull hold or a different return after impact.
- [Cancellation](../../docs/screenshots/beta-cancellation.png) also covers shaft bash. Heavy can switch to Parry, Dodge, Light attack or Shaft bash. Each has its own switch and timing controls. Underhand is a combo follow-up. Disabled rows indicate a restriction in the shared combat rules. Preparation is the initial setup, and windup is the pull back. Each percentage starts at the beginning of its own phase. Try 100% preparation and 0% windup to allow a parry only during setup. Move the windup slider to 40% and watch the gold bar grow. The percentage follows the motion, so a hold can stretch the real time.
- **Save changes** makes the whole draft your local startup configuration, including edits across sections, the selected action and divider position. **Cancel** restores the pre-edit values and frame. Both return to the compact preview. **Reset section** restores the defaults for the current section and waits for Save. Switching actions, loading a slot, resetting all or closing the window prompts you about unsaved edits.

## Find a setting

| Section | What to try |
| --- | --- |
| Animation and Recovery | Heavy attack has Pull hold in Animation and Extra on miss in Recovery. Swing style is hidden. Existing presets keep their swing variants. |
| Bash style | Compare different ways to shove. |
| Hit window | Choose which part of the blade’s path can score a hit. Watch the orange bar and white contact dot. |
| Combo window | Set how early or late you can request the next attack. Light attack lets you choose between early input and separate times after a hit or miss. |
| [Recovery](../../docs/screenshots/beta-recovery.png) | The input buffer remembers an early button press. It applies across attacks. Move early lets you walk before this action finishes. Both are limited by the actual recovery. |
| Movement | Set how far a light or heavy attack steps forward. Both moves use the same distance. |
| Parry | Set when a blow can be caught, how long it takes to return to guard and how long you can choose to kick after a successful parry. Front kick shares these settings. |
| Dodge | Adjust the start, the time you can avoid hits, the landing and how far you travel. |
| Preview setup | Set the distance and size of the dummy. Starting grip and playback speed also appear beside the timeline. |

For a window with two ends, the start must come before the end. If a reset would put them in the wrong order, reset the other end first. A kick must also fit inside the time allowed after a successful parry. Hover over a disabled Reset button for guidance.

## Read a slider and restore its default

Hover over a slider or focus its number field to see the guide. In **Full screen**, the guide explains the motion, how to adjust it, and how the change affects the current preview. In **Expanded**, the short readout follows the same selection. The measurements use the actual 60 Hz preview. For example, 40% of a heavy windup can last longer than 40% of its authored time because the axe slows during the pull.

Each **Reset** button shows the value it restores. Animation uses the stock timing for the selected style. Cancellation uses the Balanced rules. Combo percentages follow the current animation timing. You can restore the original window with **Reset section**. Resetting one value leaves its neighbors alone and stays in the draft until you choose **Save changes**. **Cancel** brings back your previous settings even if they differ from the defaults.

## Compare a hit and a miss

1. Choose **Heavy attack**, pause with Space and scrub to the white contact dot. The orange bar shows when the attack can hit.
2. Open **Preview setup** and change the dummy distance from 2 m to 3.5 m. Check how the extra recovery on a miss changes the timeline.
3. Return to 2 m and drag a white divider in the animation row. It transfers time between adjacent phases. Use the numeric fields to change durations individually.
4. Adjust **Hit window** to narrow the eligible blade arc. The percentages refer to the original contact arc. **Combo window** percentages refer to the time before handoff. Drag the white combo handles for frame-level changes. The default light attack uses a reaction deadline instead, with separate times for hits and misses.

The timeline samples the existing lab rig at 60 Hz. It includes the draw before an underhand, the parry before a kick and the actual return after contact. Live playback includes hitstop. Scrubbing skips the pause. Cancel tracks show when a parry or dodge would be accepted in the equivalent live stance. The movement track shows when footwork can resume. Defensive durations use frames.

Space toggles playback, Left and Right step one frame, and Home returns to the start. Use the numeric fields outside the timeline for precise values. Click the preview to leave a text field.

**Store** copies a draft into one of three local preset slots. **Load** brings a slot into the draft. Only **Save changes** updates the startup configuration. Both the slots and startup settings live in `user://combat_lab_beta_actions.cfg`. A slot includes the full set of actions, grip, playback speed and dummy settings. **Reset all** restores the working values without erasing slots. The stable lab and game keep their own settings.

## Regression check

```sh
godot --headless --path . --fixed-fps 60 --script tests/combat_lab_beta.gd
godot --headless --path . --fixed-fps 60 --script tests/combat_lab_config.gd
godot --headless --path . --fixed-fps 60 --script tests/combat_lab_library.gd
godot --headless --path . --fixed-fps 60 --script tests/combat_lab_playtest.gd
godot --headless --path . --fixed-fps 60 --script tests/combat_lab_npcs.gd
godot --headless --path . --fixed-fps 60 --script tests/combat_lab_sparring.gd
godot --headless --path . --fixed-fps 60 --script tests/combat_lab_encounter.gd
```
