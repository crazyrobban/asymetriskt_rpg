# asymetriskt_rpg

Robert, Paul and Linus are building a 3D medieval co-op RPG in Godot. Each player explores the world from an over-the-shoulder perspective.

[Review the January playtest](docs/playtest.md) · [Watch the second pass](docs/screenshots/playtest/second-pass.mp4) · [Try the latest changes](docs/playtest.md#second-playtest)

## Run the prototype

Open `project.godot` in Godot 4.8 and press **F5**. Choose [North Road](#north-road) for ten connected areas, the arrows beside [Visit Tavern](#the-three-sanctuaries) for a sanctuary start, **Solo Test Level** for the sandbox or **Co-op Lobby** to play together. The sandbox is a flat 100 × 100 metre plane with a one-metre grid. Walk off an edge to respawn at your starting point.

| Input | Action |
| --- | --- |
| Mouse or arrow keys and Enter | Navigate the menu |
| W A S D | Jog relative to the camera or your locked target |
| Tab | [Lock onto an enemy](#target-lock) or cycle to the next one |
| Middle mouse button | Release target lock and resume free camera movement |
| V | Toggle a slower [upright walk](docs/screenshots/walk-toggle.png) for all movement directions |
| Shift | Sprint for 8 stamina per second, or 8.4 with a weapon drawn |
| Double-tap A or D | Dodge left or right relative to the camera |
| **P** | Open the [character sheet](#character-skills-and-spell-book) and [choose a subclass](#subclasses-at-level-10) |
| **I** | Open the [inventory](#equip-weapons-and-clothing) |
| **K** | Preview moves and assign active skills to **Q** and **E** |
| **B** | Open the spell book |
| **F** | Open or close a tavern door, interact with a lock or chest, or pick up a personal item |
| **1** / **2** at the bar | Buy one ale / buy a round for the party |
| **G** | Drain a tankard and toss the empty mug, standing or seated |
| 1 | Ready [Dimension Door](#dimension-door) or cancel it (Mage only) |
| 2 | Ready [Stasis](#stasis) or cancel it (Mage only) |
| C | Toggle [sneaking](docs/screenshots/sneaking.png) for any class |
| Space | [Jump](docs/screenshots/rogue-jump.png) for 30 stamina as a Rogue or vault a low farm fence as a Warrior or Mage |
| A / D on a ledge | [Move along the rim](#rogue-climbing) as a Rogue |
| Space on a ledge | Pull up onto the roof |
| Away + Space on wall contact | Kick off toward a higher ledge |
| Ctrl at an edge / while hanging | Lower into a hang / let go |
| Mouse | Orbit the character when unlocked |
| M | Hold to see the [North Road map](docs/screenshots/playtest/map-highhaven.jpg) |
| R | Reroll the solo North Road layout and reset discoveries |
| **H** | Draw or sheathe the equipped weapon |
| **Q** | Use the first active skill (default **Sweep** with a drawn weapon) |
| **E** | Use the second active skill (default [Trauma Attack](#dagger-trauma) with a dagger) |
| Left mouse button | [Attack](#directional-attacks) or punch. Mages cast [Firebolt](#firebolt-staff) with its staff drawn. |
| Right mouse button | Hold to [raise both arms](docs/screenshots/unarmed-guard.png) and [reduce incoming damage](#shield-blocking). A [shield](docs/screenshots/blocking.png) appears below your character while blocking. |
| Esc | Close a character page, open or close the [game menu](docs/screenshots/escape-menu.png) during play, or go back in menus |

Start at a jog (3.4 m/s). Drawing a weapon slows jogging and sprinting by **10%** and raises sprint drain by **5%**. Press **H** to sheathe it. Jogging stays free. Press **V** to walk at 1.35 m/s or press it again to jog. Stopping, sprinting or sneaking preserves your pace. Hold **Shift** to lean into a sprint. Running out of stamina drops you back to your selected pace until you recover 20 stamina.

As a Warrior or Mage, face a low farm fence at arm’s length and tap **Space**. You need clearance above the rail and a clear landing. A Rogue needs 30 stamina to jump. Pick your direction and pace before takeoff. Steering or holding **Shift** in midair leaves your path unchanged. You can jump again as soon as you land with enough stamina. Wall kicks and ledge climbs cost no extra stamina. [See the changes in motion](docs/playtest.md).

[Compare walking and sneaking](docs/screenshots/player-movement.mp4) for all three classes. Walking rolls from heel to toe, with the opposite arm swinging forward. Press **C** to shift your weight, bend your knees and take shorter steps on the balls of your feet. Both gaits adjust to your height, speed, turns and the slope underfoot.

Sneaking slows you down. The **Sneaking** indicator stays visible until you toggle it off or leave the ground. A Rogue who jumps while sneaking resumes sneaking on landing. Other players see both poses in co-op.

**Esc** releases the mouse and pauses solo play. Open [Settings](#settings) to adjust the game without leaving the level. Select **Resume** or press **Esc** again to recapture the mouse. **Quit** returns to the main menu. In co-op, the game continues while your menu is open. Quitting as a guest leaves the party. If the host quits during play, the remaining players [switch hosts](#host-migration).

### Character, Skills and Spell Book

[Watch a Rogue swap Q and E and a Mage ready Dimension Door](docs/screenshots/character-pages.mp4) (36 seconds).

Press **P**, **I**, **K** or **B** during play. Use the tabs to switch pages. Press the same key again or **Esc** to go back one screen. Solo play pauses. In co-op your character stands still and the party keeps playing. The bottom of the screen shows your live health.

- **[Character](docs/screenshots/subclass-sheet.jpg)** shows your class, subclass, level, resources, next XP goal, damage, armor and block reduction. Select worn gear to inspect it in the inventory. Select an empty slot to [highlight matching items](docs/screenshots/equipment-options.png) in the backpack.
- **[Skills](docs/screenshots/skills.png)** lets you [drag Sweep or Trauma Attack](docs/screenshots/skill-slots.png) to **Q** or **E**. You can also select a skill and press its new key or click a slot. Moving a bound skill swaps the slots. Right-click a slot or focus it and press **Delete** to clear it. An empty slot does nothing.
- **[Spell Book](docs/screenshots/wildfire/firebolt-book.jpg)** shows your current mana. Mages can ready [Dimension Door](#dimension-door) or [Stasis](#stasis) directly from the book. The [Firebolt Staff](#firebolt-staff) entry explains how to cast from the weapon. Other classes see “No spells found yet”.

Both active skills are marked **Placeholder** so you can test the slots before learning skills. Basic moves are for practice previews only. Drag to rotate and scroll to zoom. You can pause the demonstration or watch at half speed. A sample weapon appears if the move needs one. Previews leave your gear and resources unchanged.

Each character keeps its own `skill_slots.json` beside its progression save. Open [Controls](docs/screenshots/controls.png) from the main menu or the Escape menu to see the current assignments.

### Player HUD

The [lower-left panel](docs/screenshots/player-hud.png) shows your name, class, level, health, stamina, mana and XP. Once you choose a subclass, its title appears beside your name. The icon still shows your base class. The notch on the stamina meter marks the cost of one dodge. Each player sees their own resources. Dimension Door and Stasis draw from the same mana bar.

Choose **Settings → Effects & audio → [Compact HUD](docs/screenshots/compact-hud.png)** to keep the meters, skills and equipment while hiding the shortcut rows. The full HUD is on by default.

The middle slots show your current skills, cooldowns and what you need to use each one. The right panel shows equipment, shield condition and shortcuts. Active movement and block controls light up. [Combat Practice](docs/screenshots/practice-hud.png) adds enemy health, helmet status, range and attack hints. On North Road, use the compass, area name and danger rating to get your bearings.

### Dimension Door

Choose a **Mage** and press **1** or select **Ready · 1** in the [spell book](docs/screenshots/wildfire/firebolt-book.jpg) to preview a pointed doorway. No staff or perk is required. You can try placement solo. To walk through a pair, start a co-op session with a second player of any class.

1. Stand on clear ground, aim at the first location and **hold left-click**. The first opening stays fixed. The Mage cannot move, dodge, sneak, jump or fight while channeling.
2. Keep holding the button and move the mouse away from the first opening. Turn to place the second door to either side or look up to suspend it in the air. Scroll up to move it farther away and down to bring it closer. The wheel sets a range of **2–20 metres** from the Mage.
3. When the HUD says **Linked**, have a teammate walk into either door. They appear at the other opening and must step clear before returning. An airborne exit drops them under gravity.
4. Aim back at the first door. The second opening disappears and travel stops until the openings are separated again. Solid obstacles stop the arch, including when you turn quickly.
5. Release left-click to close the pair. Press **1** or right-click to cancel. Losing focus, opening a menu, dying or running out of mana also ends the spell.

Channeling costs **4 mana per second**. A full bar lasts 25 seconds. Mana recovers at **5 per second** after a two-second break. The prototype transports players only.

[Placement preview](docs/screenshots/door-preview.jpg) · [Linked on North Road](docs/screenshots/door-pair.jpg) · [Airborne exit](docs/screenshots/door-hover.jpg)

### Stasis

Try it as a **Mage** in Combat Practice. Press **2** or open the [spell book](docs/screenshots/wildfire/firebolt-book.jpg) with **B** and select **Ready · 2**.

1. Stand on solid ground within **14 metres** of a small monster, animal or humanoid enemy. Aim until a blue diamond marks the target, or press **Tab** to lock on. You need a clear line of sight. Party members and enemies taller than 2.1 metres, including the Cinder King, are immune.
2. **Hold left-click** to apply [Stasis](status.md#stasis). [Blue rings](docs/screenshots/stasis.jpg) surround the enemy. Its movement and animation freeze mid-frame, even during an attack. You can look around, but you cannot move or fight. Allies can still damage the target.
3. **Release left-click** to let the enemy resume its action. A frozen swing can still hit you when it resumes. If two Mages hold the same enemy, it stays frozen until both release it.

Stasis costs **20 mana per second**, so a full bar lasts **five seconds**. Right-click or press **2** to cancel. Losing sight behind cover, running out of mana, opening a menu, switching spells or losing window focus also ends the hold.

### Firebolt Staff

Choose a **Mage**, open **I** and equip the [Firebolt Staff](docs/screenshots/wildfire/firebolt-gear.jpg) with the orange crystal. Press **H** if it is stowed. Aim at the centre mark or lock onto an enemy with **Tab**, then **left-click**. A bolt costs **15 mana** on release, deals **24 fire damage** and travels up to **32 m**. The first solid object stops it. Allow 0.92 seconds between casts.

Mana returns at **5 per second** after two seconds without casting. There is no charge for a blocked input or cancelled windup. Sweep still uses its assigned skill key. Other classes can strike with the shaft. The blue staff keeps its melee moves and sword pairing.

Rain hitting the drawn Firebolt Staff produces [brief puffs of steam](docs/screenshots/road-encounters/staff-steam.jpg) at the crystal. They become less frequent in light rain and stop under cover or when you stow the staff.

[Watch a shot clear a fence and ignite wheat](docs/screenshots/wildfire/firebolt-field.mp4). Fire spreads between neighbouring stalks of wheat, barley and flax, stops at gaps and leaves stubble. Rain puts the flames out and prevents fresh ignitions. When the shower passes, unburned rows and lightly scorched wood can catch again.

Bushes burn for 24 seconds and trees for 42 in dry weather. [Charred trees](docs/screenshots/road-encounters/smouldering-oak.mp4) hold still in the wind and smoke for another two minutes, then the last wisps fade over 15 seconds. Burned plants stay charred for that journey, including after travel and host migration.

Contact costs **4 health per second**. Staying in burning crops for 1.8 seconds triggers [Enflamed](status.md#enflamed). Steer away from other plants and wade into the river or stand in rain to put out the flames.

### Leveling and XP

On the [North Road](#roadside-encounters), a dire wolf awards **25 XP** to each party member once. Blackpine Pass remains a practice arena with no XP rewards.

In Combat Practice, defeat a raider for **50 XP** or an [imp](BEASTIARY.md) for **20–50 XP**. A resurrected imp awards no additional XP. Each co-op player earns **50 XP** when the shared practice raider falls, including kills from Bleed or Trauma. The reward appears above the HUD.

Characters start at level 1. The gold XP bar shows progress toward the next level. Reaching level 2 costs 100 XP, reaching level 3 costs another 150 XP, and each subsequent level requires 50 more than the previous one. Extra XP carries over. For example, defeating a raider at 90/100 XP puts you at level 2 with 40/150 XP.

Each reward saves your lifetime XP in `progression.json` in your character’s slot. Characters without this file start at level 1 with zero XP. Running a level directly with **F6** without a selected character keeps XP only for that session.

#### Subclasses at level 10

Press **P** and select **Subclasses** to preview the options and see how much XP you still need. At **level 10** (2,700 lifetime XP) the HUD invites you to choose and the button changes to **Choose subclass**. Existing characters at level 10 or higher can choose immediately.

| Base class | First choice | Second choice | Third choice |
| --- | --- | --- | --- |
| [Warrior](docs/screenshots/subclasses-warrior.jpg) | Defender | Berserker | Undecided (locked) |
| [Mage](docs/screenshots/subclasses-mage.jpg) | Wizard | Sorcerer | Battle Mage |
| [Rogue](docs/screenshots/subclasses-rogue.jpg) | Assassin | Ranger | Trickster |

Select a portrait to review it. **Confirm** saves the choice permanently for that character. **Choose later**, **P** or **Esc** returns to the sheet without saving. With the keyboard, use the arrows and **Enter** to select a card, then **Down** and **Enter** to confirm.

The [character slots](docs/screenshots/subclass-slots.jpg) and [party roster](docs/screenshots/subclass-party.jpg) show the choice. Base stats, equipment, skills and [perks](PERKS.md) stay the same. Each player saves their own choice in `user://characters/slot_N/subclass/choice.json`. Running a level without a slot keeps the choice for that session only.

[Watch a level-up and all three classes choosing subclasses](docs/screenshots/subclasses.mp4) (32 seconds). In co-op, a teammate’s kill can unlock the gallery while you have it open. [Watch both players reach level 10, confirm separate choices and change hosts](docs/screenshots/subclasses-coop.mp4) (40 seconds).

### Target lock

Press **Tab** to select the nearest enemy in view within 14 metres. If none are in view, the camera turns to the nearest enemy in range. A [gold diamond](docs/screenshots/target-lock.png) marks the target and the upper-right health bar follows your selection. Press **Tab** again to cycle through nearby enemies. **Middle-click** to release, or move more than 18 metres away. Defeating the enemy also releases the lock.

Hold **A** or **D** to circle while facing the enemy. Use **W** to close the distance and **S** to retreat. Double-tap **A** or **D** to dodge sideways relative to the enemy. Directional attacks keep their usual inputs and commit to the target’s direction when the swing starts. You still need to get within reach. In co-op, each player controls their own lock and camera.

### Dodging

Tap **A** or **D** twice within 0.26 seconds while grounded. Aim with the camera before the second tap. Attacking, blocking and jumping prevent a dodge. During the middle of the move, incoming strikes miss.

| Class | Dodge | Distance |
| --- | --- | --- |
| Warrior | Short sideways hop | 1.65 m |
| Rogue | Combat roll | 3.1 m |
| Mage | Sidestep | 1.9 m |
| Mage with [Teleport Dodge](PERKS.md#mage) | Blink until the first obstacle | Up to 3.7 m |

Each dodge spends 30 of your 100 stamina. The green bar shows your remaining stamina even when full. Recovery starts after one second at 20 per second. Below 30, the second tap leaves stamina untouched.

[Watch all four dodges](docs/screenshots/dodges.mp4) · [Compare the poses](docs/screenshots/dodges.jpg)

### Rogue climbing

[Watch the crossing with sound](docs/screenshots/kestrel-court.mp4) · [Wall jump](docs/screenshots/kestrel-kick.jpg) · [Dunmourn wall walk](docs/screenshots/dunmourn-lookout.jpg)

Select a Rogue in **Combat Practice** and press **9**. To try it as Wren without using a slot, run `godot --path . -- --rooftops` or press **F6** in `levels/rooftops/practice.tscn`. The same `-- --rooftops` flag works with either exported game. Practice gear stays in the lesson.

1. From the start, hold **W** and tap **Space** toward the green doors. Release movement once the Rogue catches the brass rim. Use **A** or **D** to move along it. Tap **Space** again to pull up.
2. Walk onto the brass bird between the towers. With the red banner on your left, jump toward it with **A + Space**. Release **A**. When your boot touches the wall, press **D + Space** within **0.30 seconds**. The prompt follows the camera and can show two movement keys for a diagonal approach. Holding Space through both jumps won’t work.
3. Pull up onto the green tower. For the optional crossing, turn toward the red tower, sprint with **Shift + W** and jump just before the edge.
4. Stop at a rim and press **Ctrl** to lower yourself. Once hanging, press **Ctrl** to let go or **Space** to climb back up. Sneaking resumes on landing if it was on at takeoff.

Press **R** to retry from the gallery once reached, **Shift + R** to restart at street level or **9** to return to Combat Practice.

In solo or co-op, follow the road north through Highhaven’s market and turn east at the **Kestrel Court** sign. In Dunmourn, look to either side just inside the south gate for the timber platform with gold chevrons. Kick off the red panel to reach the wall walk. Both routes use the same controls.

### Settings

Open **Settings** from the main menu or press **Esc → [Settings](docs/screenshots/playtest/settings-100.jpg)** during play. In co-op, your changes apply only to your screen and the world keeps moving. Choose **Display** or [Effects & audio](docs/screenshots/settings-effects.jpg) with the tabs or **Page Up** and **Page Down**. Use the arrows or click a value to change it. **Apply** saves both tabs to `user://settings.cfg`. **Cancel** or **Esc** discards your changes.

Changing display mode or resolution opens a [10-second preview](docs/screenshots/display-confirmation.png). Choose **Keep** to save. **Revert**, **Esc** or letting the timer expire restores the previous display and leaves other edits pending.

- **In-game UI scale** adjusts the HUD, map, inventory, skill pages and game menu. Choose **50%**, **75%**, **100%** or **125%** (the original size). The title screen and Settings stay full size. [Compare the HUD sizes](docs/playtest.md#second-playtest).
- **Windowed** resizes the window. **Bordered fullscreen** maximizes it with a frame. **Fullscreen** requests exclusive mode and **Borderless fullscreen** uses desktop fullscreen. Some desktops handle both fullscreen modes identically.
- With **FSR off**, the resolution setting scales the 3D world in maximized and fullscreen modes. The interface stays at the window or desktop resolution.
- **[Graphics driver](docs/screenshots/settings-drivers.jpg)** checks the current machine the first time you open it. Pick a verified OpenGL, Vulkan or Windows DirectX 12 backend. **Apply**, then **Restart now** or **Later**. During play, **Continue** keeps your session open. The driver changes on the next launch. In the editor, stop and run the game again. Reopen the picker to see which driver started.
- **VSync** starts on to reduce tearing. **Frame limit** starts at **Unlimited**. Pick a cap from 30 to 240 FPS to reduce GPU work. A lower cap still applies when VSync is on. Launch flags `--max-fps` and `--disable-vsync` take priority for that session.
- **FSR 2.2** starts **Off**. Choose **Quality** (67%), **Balanced** (59%) or **Performance** (50%) on Forward+ with Vulkan or DirectX 12. Each percentage sets the width and height of the 3D input. The HUD stays at full output resolution. Compare [native](docs/screenshots/fsr-native.webp) and [Quality](docs/screenshots/fsr-quality.webp) in the Amber Hart.
- You can choose a verified driver and FSR together before restarting. OpenGL keeps your saved preset inactive. In fullscreen, FSR uses the desktop output and replaces the custom 3D resolution. Switch FSR off to restore that resolution and MSAA.
- **Shadows** can be disabled. **Low** uses one shadow map over a shorter range. **High** restores four cascades and each scene’s full shadow distance.
- **Bloom** starts on. It adds a halo around bright lights and reflections. Toggle it independently of sharpening.
- **Sharpening** starts at **25**. Drag the slider from **0** to **100**, or use the arrow keys for one-point steps. Zero skips the extra pass. Sharpening works with or without FSR and leaves the HUD and menus unchanged.
- In **Effects & audio**, use **Hold for original** to see the candlelight and metalwork with both effects off. Release the mouse button or **Enter** to return to your edits. Only **Apply** changes the game.
- **Gore** defaults to on. Turn it off to hide blood and dismemberment on your screen. Damage, Bleed and the status timer stay the same for everyone.
- **Grass effect** controls windblown grass, drifting pollen and falling snow on North Road. Distant grass blends into the hillside beyond the individual blades. Nearby wheat and bushes bend around passing players. Switch it off to reduce rendering work. Crops, flowers, trees and ground snow stay visible.
- **Sound effects** controls footsteps, combat, villagers, bells and ambient sounds. **Music** controls a separate bus for future tracks. Set either to zero to mute it.

If a driver disappears, check **Display** for the fallback driver and choose **Apply** to keep it. For manual recovery, launch once with `--rendering-method gl_compatibility --rendering-driver opengl3` and apply OpenGL. The game reads the renderer section of `user://settings.cfg` [before startup](https://docs.godotengine.org/en/4.8/classes/class_projectsettings.html#class-projectsettings-property-application-config-project-settings-override).

On Linux the game tries X11 or XWayland first to avoid an intermittent [Godot Wayland shutdown hang](https://github.com/godotengine/godot/issues/123059). Godot tries native Wayland if X11 is unavailable. Use `--display-driver wayland` to request it directly.

Footstep sounds play when each foot lands. Sprint for faster, louder steps or sneak for quieter ones. In Reedford, walk from grass onto a dirt road and cross a wooden bridge. Wade through the river beside it to hear splashes until you reach dry ground. The test and combat floors sound like stone. In co-op, footsteps come from each player’s position and fade out over 20 metres.

### North Road

[Watch the new 44-second landscape tour](docs/screenshots/environment/landscape.mp4) · [Compare the visuals and frame times](docs/environment.md)

[Watch the southern journey](docs/screenshots/north-road.mp4) · [See the route map](docs/screenshots/playtest/map-highhaven.jpg) · [Visit all three sanctuaries](#the-three-sanctuaries)

Choose **North Road** for solo exploration. At the [first fork](docs/screenshots/north-road-fork.jpg), continue north through Alder Downs or turn west into Briar Glen. Both routes reach Reedford. From there you can enter Highhaven through its [south gate](docs/screenshots/north-road-gatehouse.jpg) or take Ember Ridge to the [east gate](docs/screenshots/north-road-east-gate.jpg). Stay on the ridge to bypass the sanctuary and reach Thornwood directly.

Read the signs from any approach. At the [junction inside the east gate](docs/screenshots/north-road-east-fork.jpg), turn left for the market or right for Thornwood. Arrows turn with the camera. Hold **M** for two north-up maps. The route overview stretches east–west distances for readability. The local map shows the actual terrain, paths, buildings, rivers and tavern doors at a uniform scale. Use the bearing and distance at the bottom to find the nearest **?**. Walk to it to reveal the site, even with the map closed. Each traveller keeps their discoveries until the trip ends or the host starts a new world.

| Area | Direct connections | Landmarks |
| --- | --- | --- |
| 01 · [Goldfields](docs/screenshots/north-road-goldfields.jpg) | Alder Downs, Briar Glen | Wheat, barley and flax fields |
| 02 · [Alder Downs](docs/screenshots/north-road-barn.jpg) | Goldfields, Reedford, Briar Glen | Red barns, pastures and a covered wagon |
| 03 · [Reedford](docs/screenshots/north-road-river.jpg) | Alder Downs, Highhaven, Briar Glen, Ember Ridge | Two [campsites](docs/screenshots/north-road-camp.jpg), a stone aqueduct and a timber bridge |
| 04 · [Highhaven](docs/screenshots/highhaven-fair.jpg) | Reedford, Thornwood, Ember Ridge | Safe sanctuary with a [tavern](#the-amber-hart), market square, belfry, fountain, windmill and [apple orchard](docs/screenshots/north-road-orchard.jpg) |
| 05 · [Thornwood](docs/screenshots/north-road-thornwood.jpg) | Highhaven, Frostgate Pass, Ember Ridge | A [timber shelter](docs/screenshots/north-road-shelter.jpg), [river crossing](docs/screenshots/north-road-woodland-bridge.jpg) and wildflower clearing |
| 06 · [Frostgate Pass](docs/screenshots/north-road-frostgate.jpg) | Thornwood, Ashwick | Flagged cairns mark the [climb](docs/screenshots/north-road-climb.jpg) to the snowy summit |
| 07 · [Briar Glen](docs/screenshots/north-road-briar-glen.jpg) | Goldfields, Alder Downs, Reedford | Flowering trees, a cider press, beehives and standing stones |
| 08 · [Ember Ridge](docs/screenshots/north-road-ember-ridge.jpg) | Reedford, Highhaven, Thornwood | Beacon fires, quarry cranes and watchtowers |
| 09 · [Ashwick](docs/screenshots/ashwick-arch.jpg) | Frostgate Pass, Dunmourn | Safe town with a working forge, sawyard, refugee tents, kilns and an abbey |
| 10 · [Dunmourn](docs/screenshots/dunmourn-gate.jpg) | Ashwick | Walled sanctuary, guard posts, field hospital, churchyard and funeral pyres |

The road runs 6.4 km from south to north. Each player keeps up to three adjoining terrain sections loaded. Walk through a pass, take a side road or double back without a loading screen. Your friends can explore different towns at the same time.

Your dropped gear stays where you left it for the rest of the trip, even if everyone leaves the area. Only you can see and collect it. In solo play, **R** generates a new layout and returns drops to your travel kit. Your saved inventory stays unchanged.

Follow the wheel ruts uphill into Frostgate Pass. Look back after a few steps to see footprints in the snow. The prints fade after 4.5 seconds and clear immediately when you reroll. The same seed restores the layout and daylight.

#### Roadside encounters

[Watch a wolf pounce and see the rain effects](docs/screenshots/road-encounters/wolves-and-rain.mp4) · [Try the hunt](docs/playtest.md#wolves-and-rain) · [Find the camps](docs/playtest.md#roadside-encounters)

Look for dens **47–82 m** off the main road and side trails, among the grass and shrubs beyond the fields. Awake wolves [patrol the hillside](docs/screenshots/road-encounters/wolf-patrol.mp4), pause and sniff. Their forward 180° covers **17.2 m**. Behind them the range is **8.6 m**. Sneaking halves both distances.

Roughly a third start [asleep](docs/screenshots/road-encounters/sleeping-wolf.jpg). Sneak with **C** to slip past. Moving normally within four metres or hitting the wolf wakes it.

Wolves chase at **5.8 m/s** and circle before striking. A pounce can cover **6.66 m**. When **Pounce** appears, sidestep the [leap](docs/screenshots/road-encounters/wolf-pounce.jpg) or hold block. A blocked leap pushes you back about a metre, less if a wall or tree stops you.

Wolves and bandits keep fighting while a party member stays close. To break pursuit, draw the enemy at least **21 m** from home and get everyone more than **15 m** away. The three sanctuaries remain safe.

Either Reedford campfire can be empty. At least one has [one to three bandits](docs/screenshots/road-encounters/bandits.jpg). Alert one and the others at that fire can join in. Press **Tab** to change targets. Watch for **Aim locked** and sidestep the archer’s shot.

The seed sets the initial positions, sleeping wolves and camp guards. A killing blow sends a wolf tumbling in the direction of impact. Its body settles on the terrain. Defeated enemies stay down for the rest of the trip, including after a change of host. Each wolf awards **25 XP** per player. Bandits give no XP and neither drops loot. In solo play, **R** rolls a fresh journey.

#### Searching the barns

Follow the question marks beside the road in **Alder Downs**. Each trip has one open barn and one locked barn. Press **F** at the locked door. Set each of the three pins with **F** when the pointer crosses the gold band. A miss resets the lock.

Press **F** beside the chest, then click an item or press **1** or **2** to take it. Press **Esc** to leave. One player can search at a time. Remaining items stay in the chest for the next visitor. An empty chest disappears when you close it. The leather pieces are travel supplies. A spare replaces the matching piece when it wears out.

Meet [Highhaven’s shopkeepers](docs/screenshots/north-road-shopkeepers.jpg) in the sanctuary square. Look for wheat on the green [Provisions](docs/screenshots/north-road-provisions.jpg) awning and shears on the red [Outfitter](docs/screenshots/north-road-outfitter.jpg) awning. Walk up to the front of either counter to see the grocer wave or the tailor present his wares. The displays are decorative. Trading is planned for RPG-94. See [market art and previews](tools/market/README.md) to rebuild the props or take screenshots.

In Thornwood, follow the **?** east of the road to reveal the cave entrance. Its descending entrance and three connected chambers vary with the world seed. The cave is almost completely dark: open the inventory with **I** and equip the torch from your bag. It occupies the off hand, replacing a shield or other off-hand item and leaving no room for a two-handed weapon. Walk inside and back out without a loading screen. The cave prototype has no enemies or loot.

To replay the pictured route, choose an area number with `--zone=1` through `--zone=10`. Start at `--zone=7` or `--zone=8` to try a three-way junction immediately. Omit `--seed=681` to randomize the terrain, bends, building plots, harvests and daylight.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=681 --zone=1
```

Use `--cave` instead of `--zone=1` to start near the cave for a playtest. See [the streaming checks](docs/streaming.md) for a round trip through every main pass, memory figures and a co-op test.

Edit [the area profiles](levels/world/north_road/biomes.gd) to tune the eight 500 × 800 m terrain sections and two side valleys. Each section has five sites. Keep fields and rivers on `LOWLAND` or `WOODS` terrain. Place side exits between sites, away from bridge landings. Use `Route.area_at(x, z)` to distinguish a side valley from the main road at the same latitude.

#### Weather on the road

The party shares a seeded forecast. Clear and rainy spells usually last several minutes, with gradual transitions. Exposed gear and [villagers’ clothing](docs/screenshots/playtest/rain-resident.jpg) grow darker and shinier. Puddles collect in low spots and wheel ruts. Watch rain rings on puddles and rivers. Stand under an [awning](docs/screenshots/playtest/awning.jpg) or [gate](docs/screenshots/playtest/rain-gate.jpg) to dry off while rain continues outside. The ground stays damp after the shower passes.

At the bridge in Reedford, lower the camera below the surface to see the underwater tint and hear the sound change. Wade through the river and return to land. Your [wet boots and clothes](docs/screenshots/playtest/wading.jpg) drip and dry over about 12 seconds. The **Sound effects** slider controls the recorded [rain](assets/audio/road/rain.ogg), [river](assets/audio/road/river.ogg) and [drinking sound](assets/audio/tavern/glugg.ogg).

For a solo playtest, add `-- --weather=fast` to run six times faster through the forecast. Use `--weather=clear`, `--weather=clouds` or `--weather=rain` to hold one sky. These switches have no effect in co-op.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=681 --zone=3 --weather=rain
```

### The three sanctuaries

[Watch the 90-second tour](docs/screenshots/sanctuaries.mp4) · [Starting points](docs/screenshots/sanctuary-menu.jpg) · [Art sources](tools/havens/README.md)

Compare the [town entrances](docs/screenshots/compare-streets.jpg), [residents](docs/screenshots/compare-residents.jpg) and [portraits](docs/screenshots/compare-portraits.jpg) side by side on seed 667. As the light fades, the [crows](docs/screenshots/compare-crows.jpg) descend from the rooftops to the roadside.

Walk through the open church doors in [Highhaven](docs/screenshots/playtest/highhaven-nave.jpg), [Ashwick](docs/screenshots/playtest/ashwick-porch.jpg) and [Dunmourn](docs/screenshots/playtest/dunmourn-nave.jpg). The aisle leads to the altar. You can walk back outside through the same doorway.

Use the arrows beside **Visit Tavern** or focus the button and press **Left** or **Right**. Choose the middle button to enter the named town. In co-op the host picks the destination. Everyone shares the road layout and the town clock. Compare the same four players in [Highhaven](docs/screenshots/party-highhaven.jpg), [Ashwick](docs/screenshots/party-ashwick.jpg) and [Dunmourn](docs/screenshots/party-dunmourn.jpg) on seed 806756.

| Tour | What to try |
| --- | --- |
| 0:00 · Highhaven | Pass the [market stalls](docs/screenshots/highhaven-neighbors.jpg), approach the water carrier for a wave, watch the well bucket rise or follow the [harvesters](docs/screenshots/highhaven-harvest.jpg). Look up for crows crossing between roofs. |
| 0:25 · Ashwick | Follow the hammer blows to the [forge](docs/screenshots/ashwick-forge.jpg). Find the sawyers by the burned houses and two travelers [sharing a campfire](docs/screenshots/ashwick-camp.jpg) beside the tents. Smoke and ochre light soften the colours. |
| 0:43 · Dunmourn | Walk past the saluting guards into the cold grey streets. Look for the [field medic](docs/screenshots/dunmourn-medic.jpg) and [Maren](docs/screenshots/dunmourn-maren.jpg) at [Eirik’s grave](docs/screenshots/dunmourn-vigil.jpg) on opposite sides of the street. Approach a feeding crow, then back away and wait for it to return. Look for [candles and poppies](docs/screenshots/dunmourn-graves.jpg) in the burial ground and follow the pallbearers to the north. |

The [procession](docs/screenshots/dunmourn-procession.jpg) starts at 1:06 in the film. At 1:13, watch Maren bow, cry and wipe her cheek. Her face is unique to her.

Switch **Gore** off to hide blood on the wounded, the dead and the ground. The carts, graves and shrouds stay visible. The residents are ambient characters. You can order ale in all three towns.

To replay the tour layout, substitute `highhaven`, `ashwick` or `dunmourn` for the starting town.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=667 --sanctuary=dunmourn
```

### The Amber Hart

Every sanctuary has a tavern. Look for the door symbol on the local map. Astrid runs **The Amber Hart** in Highhaven, Hilda runs **The Bell and Anvil** opposite Ashwick’s forge and Rowan runs **The Last Lantern** near Dunmourn’s citadel. Doors, seats and orders are shared within each venue.

[Watch a four-player visit](docs/screenshots/amber-hart.mp4) (37 seconds) · [The five residents](docs/screenshots/amber-hart.jpg) · [Astrid at the bar](docs/screenshots/amber-hart-astrid.jpg) · [A round for four](docs/screenshots/amber-hart-round.jpg) · [Sharing a table](docs/screenshots/amber-hart-toast.jpg) · [Art sources](tools/tavern/README.md)

From the North Road, look for the gold stag on the windmill side of Highhaven’s main street. Press **F** from either side to open or close the doors. Step clear of the swing. Walking away leaves them as you set them. **Visit Tavern** starts you outside the same building. In the **Co-op Lobby** the host can take everyone there together. All players get the same road layout. Rerolling is disabled in co-op.

The North Road [prepares the room](docs/screenshots/amber-hart-arrival.jpg), the streets and the river behind the loading screen on OpenGL, Vulkan and DirectX 12. The first visit can take longer while the driver compiles the shaders. You can still walk into the tavern without a second loading screen. In solo play, rerolling the road with **R** also shows progress.

- Press **F** at the bar to talk to Astrid. Choose **1** for your own Honeygold Ale or **2** to buy one per party member, including yourself. Click the buttons to order with the mouse. **Esc** leaves the bar without cancelling a paid order.
- Astrid slides each foamy tankard onto a coaster. Look for **Yours** in co-op. Press **F** nearby to take it. Press **G** to tip it back and throw the empty mug onto the floor. Finish your ale before ordering another. A new round needs everyone’s mug to be empty.
- Press **F** beside a free chair to sit or stand. Look around with the mouse. Four regulars keep their seats, leaving twelve for visitors.

Ale costs **2 copper** per mug. The buyer pays for the whole order. Until the game has a shared currency system, each character gets a separate 24-copper tavern purse for the current world. Leaving the building preserves your tab. Starting a new world resets it.

To start outside the door on a repeatable layout, run `godot --path . levels/world/tavern/visit.tscn -- --seed=667`.

To check stutter, run `godot --path . --disable-vsync --script tests/tavern_pacing.gd -- --seed=667 --from-street --sanctuary=highhaven --full-hd` with a real display. Substitute `ashwick` or `dunmourn` to time the other inns. It reports loading time separately, then the 95th percentile, slowest frame and count over 33.3 ms for each part of the visit. Repeat with the same settings to check the second visit. Seed `669` puts the inn on the other side of the road.

Add `--from-street --sanctuary=highhaven --full-hd` after the seed to test entering from the road at 1080p. To compare the three towns, a bridge, woodland, fields and mountains, run `godot --path . --disable-vsync --script tests/road_pacing.gd -- --seed=667 --sanctuary=highhaven --full-hd`. Use the same settings on both revisions. The test jumps between locations twice and reports arrival, running and turning separately. Add `--csv=frames.csv` for individual frame times, draw calls, primitives and video memory.

### Standalone valley test

The main menu now uses North Road. Open `levels/world/valley.tscn` with **F6** to test the original valley in isolation. Start on the southern approach. Follow the road across the first bridge, past the windmill and through the village. Continue over the mountain pass to the second river. You can leave the road to explore the woods, meadows and fields. The mountains mark the boundary and the cottages have no interiors.

[Watch the wind move through the valley](docs/screenshots/wind.mp4) · [See the woodland](docs/screenshots/woodland.png)

Walk through a meadow to see grass part around your boots and spring back behind you. Look for butterflies near the flowers. The same gusts move the grass, crops, ferns and tree branches. Wade beside a bridge to see splashes and ripples at each footfall. The deck stays dry.

The valley is a solo exploration level. **R** generates a new layout and returns dropped items to your bag. Your travel kit starts with your saved outfit. Equipment changes and drops here are temporary and do not change your saved inventory. **Esc** opens the game menu.

The upper right shows the seed. To revisit the [pictured valley](docs/screenshots/environment/valley-after.jpg), run the following command from the project root. Replace `681` with another seed to replay a different layout.

```sh
godot --path . levels/world/valley.tscn -- --seed=681
```

[Watch the village approach](docs/screenshots/valley.mp4) · [See the farms from above](docs/screenshots/valley-farms.png) · [Riverbank reflections](docs/screenshots/riverbank.png) · [View from the bridge](docs/screenshots/river-bridge.png)

### Combat Practice

Choose **Combat Practice** from the main menu to fight a raider with your selected character, or run `levels/block_practice.tscn` with **F6** as a Warrior. Walk toward the raider to draw it out. Hold right mouse through the mace swing to block, step away to dodge, or sprint away to escape. An unblocked raider hit costs 10 HP before armor. Press **R** to restart.

Press **7** for the [Cinder Trial](#cinder-trial) against Gorgomoth. Press **8** for the [Blackpine Pass Bestiary](#blackpine-pass) to inspect five more enemies or fight them solo. As a Rogue, press **9** for [rooftop practice](#rogue-climbing).

Face the enemy, release block and left-click. Wait for the gold bar below the combat controls to refill before attacking again. Misses also use the cooldown.

| Attack | Damage | Rogue cooldown | Warrior and Mage cooldown |
| --- | --- | --- | --- |
| Punch within 1.5 metres | 5 | 0.40 s | 0.65 s |
| Sword attack on blade contact | 10 | 0.70 s | 0.88 s |
| Mace | 12 | 0.96 s | 0.96 s |
| Dagger head strike | 15 | 0.53 s | 0.53 s |
| Dagger Trauma Attack | 5 | 0.53 s | 0.53 s |

#### Knock off the raider's helmet

1. Open **I**, equip **Flanged mace**, and close the inventory. In Combat Practice or co-op, face the armored raider at close range.
2. Use **Sweep** (default **Q**) to knock it down, or let a teammate knock it down. Start **W + left-click** while the two-second **PRONE** ring is filling. A connecting mace overhead deals 5 damage and knocks the helmet off once. A standing hit leaves it attached.
3. Equip **Dagger** or have your teammate approach with one. Use **W + left-click** for a close head strike after the raider stands up. While it is still down, **S + left-click** aims low. A dagger hit on the exposed head deals 15 damage. The helmet blocks dagger hits before removal and the breastplate keeps blocking body hits afterward.

The raider stays unhelmeted until defeated. A new raider starts fully armored. The host shares the armor state and damage, while each machine simulates the falling helmet.

#### Dagger Trauma

With the helmet off, face the raider at close range and use **Trauma Attack** (default **E**) when prompted. The dagger aims low against a prone raider. You still need to hit the exposed head. The strike deals 5 damage and starts a five-second **TRAUMA** countdown. Each successful application or refresh produces a [pink ring and sparks](docs/screenshots/trauma-impact.png) at the point of impact, with a low thud that follows the SFX volume setting.

During the countdown, **65% of each direct hit** from anyone in the party builds the [pink meter](docs/screenshots/trauma.png). The opening strike adds 3.25. A teammate's 12-damage mace hit brings the total to 11.05. Land another Trauma Attack to renew the five seconds. The accumulated amount stays when the timer runs out.

The raider dies when its HP falls **below** the pink meter, even after the countdown ends. At 11.05 Trauma, 12 HP is safe and 11 HP triggers **TRAUMA DEATH!** Bleed can cross that threshold without increasing Trauma. A fresh raider starts at zero.

[Flanged mace](docs/screenshots/mace.png) · [Armored raider](docs/screenshots/great-helm.png) · [Helmet knockoff](docs/screenshots/helmet-off.png) · [Dagger](docs/screenshots/dagger.png) · [Blender sources](tools/weapons/README.md)

#### Weapon stances

Press **I** and equip a weapon to draw it. Press **H** to stow your gear at the hip or on your back while keeping it equipped. You can turn normally, punch and block with empty hands. Press **H** again to draw. Finish an attack or dodge and release block before switching.

[Watch all 12 weapon sets](docs/screenshots/weapon-motion.mp4) in a 36-second comparison. The attacks play in slow motion. Compare the [ready stances](docs/screenshots/weapon-guards.png) and [foot placement from behind](docs/screenshots/weapon-stances.png). A sword leads with a long step, a greataxe uses a wide base, and a pair of daggers sits low. Each fighter shifts weight over planted feet, tightens their grip and braces for contact.

- With a sword, axe or mace and shield, the shield-side foot leads. Hold **right-click** to [raise the guard](docs/screenshots/shield-guard.png).
- The Rogue uses a reverse grip with one or two daggers. Equip **Dagger** followed by **Off-hand dagger**. All classes cross both blades when blocking.
- The greatsword sweeps out to the character’s right at rest. Press **H** to [carry it point down](docs/screenshots/weapon-carry.png).
- A solo [staff](docs/screenshots/playtest/staff.jpg) rests upright in both hands with the end just above the ground. Equip a sword as well to [move the staff to the left hand](docs/screenshots/weapon-pairs.png). Normal attacks alternate hands for both dual-wield combinations.

#### Greataxe combat lab

Start with the [recovery playtest guide](tools/combat_lab/README.md) to compare movement and input buffering after a kick or grounded overhead.

See the [great axe completion and improvement checklist](tools/combat_lab/greataxe_checklist.md) for the remaining attacks, transitions and playtests.

Open [Combat Lab](tools/combat_lab/combat_lab.tscn) in Godot 4.8 and press **F6**. Switch between **Playback** and **Playtest** with **F2** or the top tabs. [playtest.tscn](tools/combat_lab/playtest.tscn) opens the same lab directly in Playtest.

- In [**Playback**](docs/screenshots/greataxe-moveset.png), choose a move. Drag the phase bar to scrub the current attack, press **Space** to pause or **Right** to advance one frame. Drag in the arena to orbit and scroll to zoom.
- Under **Heavy → Timing**, enable **Chain into underhand** and **Finish on underhand hit** to watch the full combo. The underhand and overhead use the same timing controls as their standalone versions. **Jumping overhead** is a separate playback example at 2.5 m. It has no Playtest binding.
- [**Overhead → Grip change**](tools/combat_lab/README.md#grounded-overhead-into-the-opposite-grip) uses one recovery after hits and misses. Enable **Overhead switch in Playtest** to try it from idle or a successful underhand.
- [**Light miss → Grip change**](tools/combat_lab/README.md#missed-light-into-the-opposite-grip) carries the axe through a low change of hands. Enable **Miss switch in Playtest** and miss at 3.5 m. The existing underhand takes priority if queued.
- [**Light hit → Grip change**](tools/combat_lab/README.md#light-hit-into-the-opposite-grip) uses recoil to change hands after a hit. Enable **Hit switch in Playtest** and left-click once. A queued heavy takes priority. Hit and miss switches are independent.
- [**Underhand → Grip change**](tools/combat_lab/README.md#underhand-into-the-opposite-grip) previews the hand change on the descent. Enable **High switch in Playtest** and press **Q**. A queued overhead still takes priority on a hit.
- [**Heavy → Grip change**](tools/combat_lab/README.md#heavy-into-the-opposite-grip) previews a low handoff into the opposite guard. Enable **Low switch in Playtest** to try it after an unchained heavy. A queued underhand keeps its original grip.
- **Parry**, [**Front kick**](docs/screenshots/greataxe-parry-kick.png) and **Dodge** preview an incoming strike. The kick preview begins with a successful parry.
- Open [**Opponent**](docs/screenshots/greataxe-knight.png) and choose **Knight**. The great axe has a heavy diagonal, a light cut and an overhead. The greatsword has a horizontal cut and an overhead. Choose left or right from your own perspective for side attacks. Both overheads come from the center and use **W + right-click**. Pause Playback to compare attacks at the same frame.
- In [**Playtest against the knight**](docs/screenshots/greataxe-knight-play.png), the selected attack repeats. **T** pauses and opens **Opponent**. Switch back to **Training dummy** for the original drills. Both modes and preset slots share opponent settings.
- In **Playtest**, press **Esc** to pause and use the same controls. Click the arena to resume. **Timing** changes apply to the next attack. Changing target distance or size restarts the encounter.
- Use **Combat speed** or **− / +** to slow or speed up the fighters and input windows together from 0.1× to 2×. The camera stays responsive. Try 0.5× while learning a chain. **F11** toggles the interface.
- In **Light → Chain**, choose **React after hit or miss**. Wait for the result, then press **F** while the mint bar is visible. A [hit at 2 m](docs/screenshots/greataxe-workbench-play.png) offers **Diagonal heavy** for 250 ms. A [miss at 2.5 m](docs/screenshots/greataxe-reaction-miss.png) offers **Rising underhand** for 350 ms. Adjust each from 50 to 600 ms. Durations use combat time, so 0.5× speed doubles the time to react. Skipping the input lets the fighter return to guard. The recoil or low return slows as needed to keep the axe moving until the window closes.
- Select **Early queue** to compare the original light input timing. Older presets open in this mode. For early queues, Heavy and Underhand, drag the mint handles or adjust the start and end percentages under **Chain**. They refer to the time up to the transition. **Restore window** restores the defaults for the selected mode.
- **Save** and **Load** use three local preset slots shared by both modes. **Reset tuning** restores the lab defaults. These settings only affect the lab.

The following controls apply in Playtest.

| Input | Playtest action |
| --- | --- |
| WASD, Tab, middle mouse | Move, toggle target lock, release lock |
| Mouse, wheel | Look around when unlocked, adjust zoom |
| Left-click, F | Light or heavy from the current grip. F stays heavy while moving forward or backward. |
| A or D + left-click or F | [Open from the left or right](tools/combat_lab/README.md#directional-attacks-in-playtest). Change grip during the draw if needed. Follow-ups keep their grip. |
| W + left-click | Grounded overhead from guard or after an underhand hit |
| S + left-click | Shaft bash. W and S take priority over strafing. |
| Q | Underhand from guard, after a heavy or after a confirmed light miss |
| Direction + right-click | Parry |
| Right-click again after a successful parry | Kick with or without a movement key while the prompt is visible |
| Direction + Space | Dodge in the chosen direction |
| T, R | T cycles dummy drills or opens the knight settings. R resets the encounter. |
| C, H | Toggle the timing and grip indicators or the controls list. |
| Esc | Pause and release the mouse. Click to resume. |

The guide assumes a stationary opponent directly ahead. Press **F** when the green bar appears to queue the next attack. A heavy leads into the underhand with extra windup on a miss. An underhand hit unlocks the grounded overhead. Skip the input to recover. Try the bash at 1.6 m, light at 2 m and missed light at 2.5 m.

In the [parry drill](docs/screenshots/greataxe-moveset-play.png), stay within 2.5 m and face the opponent. Hold the displayed direction and right-click on **Parry now**. After a successful parry, right-click again to kick. Holding the button or pressing it before contact will not queue the kick. The default window is 16 combat frames. Use **A + right-click** for [attacks from the right](docs/screenshots/greataxe-right-parry.png) and **D + right-click** for attacks from the left. For the dummy in Playback, **Parry** and **Front kick** let you choose the incoming side under **Target**. In the studies view, choose **From right · Previous** to compare the original pose. The forward and backward parries still use provisional poses. The drill checks timing, direction, range and facing. Changing the distance or size can move the weapons away from their calibrated visual contact point.

##### Earlier animation comparisons

Launch `godot --path . tools/combat_lab/combat_lab.tscn -- --studies` for the older comparison controls, transitions and paired parries. The normal lab loads saved timings with the current moveset. The following comparisons refer to the studies view.

- In **Light cut → Timing**, compare the default [Explosive light cut](docs/screenshots/greataxe-explosive-light.png), [Weighted light cut](docs/screenshots/greataxe-weighted-light.png) and **Previous light cut**. The explosive cut gives the hips more time to lead while the head of the axe drifts farther back. Its 245 ms windup, 95 ms acceleration and 125 ms strike keep the same 950 ms base duration as the weighted cut. Try 2 m for contact and 2.5 m for a clear view of the full arc. The style selector swaps stock phase durations in both modes. Older presets retain their original style.
- Select **Heavy → Timing** to compare [Extended follow-through](docs/screenshots/greataxe-extended-finish.png) with [Explosive diagonal](docs/screenshots/greataxe-explosive-heavy.png) and **Previous diagonal**. The first two share the same hip drive, timing and blade path. In the extended version the right hand slides up the shaft after impact, leaving a slight bend in the elbow at the low finish. Compare at 2 m for a hit and 2.6 m for a miss. Select **Heavy → Underhand** to inspect the transition. Saved presets keep their original heavy style.
- Select **Heavy → Underhand** and open **Timing**. Compare [Weighted long step](docs/screenshots/greataxe-weighted-step.png) with [Grounded long step](docs/screenshots/greataxe-grounded.png) at 0.5×. Both advance up to 88 cm. The weighted version shifts farther onto the right leg, extends the hips higher as the left foot skims forward and sinks onto the front knee after the blade peaks. [Two-step underhand](docs/screenshots/greataxe-two-step.png) advances up to 40 cm and **Previous underhand** stays in place. The load takes 415 ms and the upward release takes 305 ms, with 200 ms more load after a missed heavy. Enable **Finish on underhand hit** in Playback at 2.5 m to see the full chain. The default [Grounded overhead](docs/screenshots/greataxe-grounded-overhead.png) carries the axe back over the head and steps forward up to 36 cm during the downswing. The step shortens at close range. Select **Jumping overhead** for comparison in Playback. The jump can overshoot at 2 m. In Playtest, press **F** during the heavy attack input window to follow up. The earlier backhand remains in the comparison previews.
- Select **Shaft bash** to compare [Explosive drive](docs/screenshots/greataxe-explosive-bash.png) at 1.6 m with **Previous hop** at 1.15 m. The new bash follows a left-foot plant with a short two-handed shove. On contact, step back with the right foot first, then bring the left foot back into guard. Try 2 m for a miss. Press **F2** and use **S + left click** to try the selected style in Playtest.

##### Original study shortcuts

For the original comparison panels and shortcuts below, open [preview_stage.tscn](tools/combat_lab/preview_stage.tscn) with **F6**. The lab opens on [**E Heavy**](docs/screenshots/greataxe-guard-heavy.mp4) in low guard with the dummy 2 m away. With **Loop** on, the fighter spends 1.25 s in guard before each swing. Turn it off and press **E** at any point in the weight shift. The hips turn first, the hands slide from 64 cm to 50 cm apart, and the axe joins **7 Grip** before the slow pull. Press **7** for the original heavy and **E** to return.

**E Heavy** starts with [solo recovery through low left guard](docs/screenshots/greataxe-low-return.mp4). With **Forward step** at zero, press **M** to compare a hit at 2.00 m with a miss at 2.60 m. Watch the upper hand slide up the shaft as the rear heel settles, then the front foot steps back. **Recovery** sets the return time from the low finish, initially 620 ms. A miss carries farther and takes another 300 ms.

Enable **U Underhand** to keep attacking from the low finish. [Compare a hit with a miss](docs/screenshots/greataxe-missed-heavy.mp4). With **Forward step** at zero, press **M** to switch between 2.00 m and 2.60 m. At 2.00 m both attacks connect. At 2.60 m the heavy misses and the underhand still reaches. The missed cut carries farther outside the left leg, adding 100 ms to brake the axe and 100 ms to load the legs before the usual lift. Try 2.80 m to miss both. Switch **U** off for the solo heavy or press **8** for the previous combo with the same timing on hits and misses.

Select [**L Light**](docs/screenshots/greataxe-light.mp4) for the light attack, grip changes and shaft bash. Press **F** for a light or **E** for a heavy from guard. From the left grip, the fighter switches back to the right before either attack.

Press [**I Low guard**](docs/screenshots/greataxe-guard.mp4) to compare the two ready stances. The fighter keeps the wide grip, draws the hands closer to the body and bends the knees. Weight shifts between planted feet over two breaths. Use **V Front** for an unobstructed view. Turn **H**, **M** and **U** off and press **F** to see a single light return to guard. With **Loop** on, the light starts after a full idle cycle (2.6 s in the original guard or 7.2 s in low guard).

Press **Y** to open the [left parry drill](docs/screenshots/greataxe-left-parry.mp4) or return to the attack lab. Select **1** for a diagonal great axe or **2** for a horizontal greatsword. Both come from the defender's left. Watch the same step to the right with a different shaft angle calculated from each incoming path. The gold dot marks weapon contact.

The [front kick](docs/screenshots/greataxe-front-kick.mp4) starts enabled. After a successful short counter-sweep, the defender steps in on the right foot, lifts the left knee and draws the axe back to the right. Boot contact sends the opponent back 0.88 m. The drill ends in guard with the fighters 1.92 m apart, within reach of the heavy diagonal. The gold band shows the half-second parry stagger. A green tick marks kick contact.

In manual mode, press **Q** after the parry input to queue the kick or within the first quarter second after contact. Skip **Q** to recover normally. A failed parry cancels the follow-up. A missed kick leaves the opponent in place.

Press **C** to cycle through the [simple counter-sweep without a kick](docs/screenshots/greataxe-simple-parry.mp4), the [downward parry](docs/screenshots/greataxe-down-parry.mp4), the [full counter-sweep](docs/screenshots/greataxe-counter-sweep.mp4), the original parry and the front kick. The two short sweeps include the stagger.

Press **M** for manual timing. Hold **D** and press **Space** or right-click during the green window, or tap **F**. A deflection requires both timely input and contact between the blade and the clear shaft between the hands. Press **Space** to pause, **Right Arrow** to step, or **R** to replay. Drag with the left mouse button to orbit. The drill previews one parry direction and has no gameplay damage or riposte.

Press **Q** from guard in **L Light**. The [front foot push-off](docs/screenshots/greataxe-push-off.mp4) starts enabled. On contact the lead leg compresses, the heel rolls up and the fighter hops back low. The rear foot lands five frames before the lead foot. Toggle **K** to compare the [previous power bash](docs/screenshots/greataxe-power-bash.mp4) at the same distance. Toggle **P** to compare the [original shove](docs/screenshots/greataxe-bash.mp4). Try **1.15 m** for contact or **1.60 m** for a miss against the standard target. Use **G** to switch grips before either test. Only the shaft between the hands can push the dummy, with no cutting damage or automatic follow-up. **Tip trail** tracks the middle of the shaft.

A power bash hit staggers the dummy and sends the fighter into a short backward hop. A miss leaves the fighter grounded. Higher **Resistance** increases the hop and reduces pushback. **Stagger** sets the base push distance. With default settings, the fighter retreats 42 cm and the dummy moves 66 cm. The lab displays the separation gained until the next attack resets the spacing. Press **R** to reset immediately.

Press [**G Swap grip**](docs/screenshots/greataxe-swap.mp4) from either guard in **L Light**. The upper hand guides the axe upright as the lower hand opens and passes outside it. Switch **Loop** off to hold the new grip. Use **Space** and **Right Arrow** to inspect the handoff. **F** from left guard switches back before starting the existing right-handed light. A grip change cannot interrupt an attack or a combo.

[Watch the light hit lead into a heavy](docs/screenshots/greataxe-chain.mp4). **H Hit → heavy** starts enabled. At 75% resistance, the light connects on frame 26. The hips turn back as the hands slide down the shaft from 64 cm to 50 cm apart. The heavy starts on frame 41 and connects on frame 109. Press **H** to toggle this transition.

[Watch the missed light lead into a heavy](docs/screenshots/greataxe-miss.mp4). Set **Target range** to **2.50 m** at standard size. The light passes clear, the fighter draws the handle inward while the axe head trails, and the heavy connects on frame 127. **M Miss → heavy** selects this follow-up. Turn **H**, **M** and **U** off for the original standalone light.

Press [**U Miss → underhand**](docs/screenshots/greataxe-rise.mp4) in **L Light**, then **F** to strike. At **2.50 m** with standard target size, the light misses, the heavy underhand connects and the fighter jumps into the overhead. Try **2.80 m** to see a missed underhand recover to guard. **M** restores the previous miss transition. **H** still controls the follow-up on a light hit.

With **U** selected, **B Deep draw** switches between the two backhand windups. [Compare them at half speed](docs/screenshots/greataxe-draw.mp4). Press **F** after switching to replay the light. The deeper draw takes the axe head down and back alongside the left leg as the hips start the return. Switch **T** off to compare just the windups.

With **U** and **B** enabled, press [**T Steep**](docs/screenshots/greataxe-steep.mp4) to compare the two rising cuts. Press **F** after each switch. The steeper cut drives the hips up first and keeps the head low for a few more frames. At 2.50 m it hits on frame 88, one frame earlier than the previous cut. Both reach the same high finish and land the jumping overhead on frame 143.

The jumping overhead in **9 Triple**, **0 Leap** and **J Drive** also needs an underhand hit. **V Front** removes the target, so the fighter stays grounded. Orbit with the right mouse button to see a jump from the front with the target present.

[Compare light impacts and a miss](docs/screenshots/greataxe-impact.mp4). **Height** and **Width** resize the raider and its collision capsule. **Resistance** starts at 75%. On contact the axe slows while the shoulders carry forward and the elbows bend. With **H** off, pause with **Space** near frame 31 and drag **Resistance** down to 0% to see the full swing at that frame. To test a miss, set both size sliders to 60% at 2 m. The original follow-through plays whenever the blade misses.

Press [**J Drive**](docs/screenshots/greataxe-drive.mp4) for the full heavy combo. The axe starts down in midair and hits on frame 171, just as the left foot lands. The rear heel settles later while the knees and chest absorb the strike.

Press [**0 Leap**](docs/screenshots/greataxe-leap.mp4) to compare the original timing. The fighter jumps 45 cm forward and raises both hands overhead. Watch frames 158–165 from the side to see the chest drive forward while the axe still trails behind. The lead foot lands on frame 171 and the overhead connects on frame 175.

Press [**9 Triple**](docs/screenshots/greataxe-triple.mp4) for the shorter jump. The rear foot starts forward as the diagonal cut descends. The knees bend while the underhand is still rising. As the fighter arches back, the top hand slides down to within 14 cm of the lower hand. The fighter jumps 39 cm forward and plants the left foot four frames before the overhead hits on frame 167. Press **V** for a clear view without the target.

Press [**8 Combo**](docs/screenshots/greataxe-combo.mp4) to compare the original two swings. At the low finish of the diagonal slash, the right foot steps forward about 42 cm. Both knees bend and the hips drive upwards while the axe stays low. The opposite edge follows a steeper path to the high finish. The two swings hit on frames 68 and 115. Press **V** to inspect the step and the high finish from the front.

Press [**7 Grip**](docs/screenshots/greataxe-end-grip.mp4) to compare the solo slash. The left hand holds the shaft about 8 cm from the butt. The axe draws low around the right hip with the hands 50 cm apart. The upper hand slides 9 cm toward the lower hand as the axe accelerates. After contact on frame 68, the axe continues down outside the left foot and slows near frame 80. Compare [**6 Slash**](docs/screenshots/greataxe-braced-slash.mp4) at the same distance. Both grips follow the same diagonal cutting plane. Press **V** to see it from the front without the target or hitstop. Press **V** again to restore the target. Pause with **Space** and press **4 Body** for the [original unarmed rehearsal](docs/screenshots/greataxe-body-study.mp4). Use **5 Finish** for the [original overhead](docs/screenshots/greataxe-body-driven.mp4) and **6 Slash** for the braced version at the same frame. Turn on **Tip trail** to inspect the arc. [Watch the planted strike at full speed and in slow motion](docs/screenshots/greataxe-braced.mp4) or inspect the [low backswing](docs/screenshots/greataxe-backswing.png).

- With **Offset swing** enabled, press **1 Close** for Compact, **2 Long** for Extended or **3 Turn** for Rotational. All three share the same backswing angle. In Rotational, the Warrior raises the front knee as the axe comes up and plants the foot two frames before impact. The hips lead the cut from the base of the raider's neck through the torso to the opposite upper thigh. The blade finishes low on the left and lifts clear before returning to guard. Switch during playback to restart, or pause with **Space** and switch at the same frame. Set the distance to **2.8 m** to see the full swing without hitstop. [Compare frames 55, 59, 63, 65, 67 and 74](docs/screenshots/greataxe-braced.png).
- In the ten armed heavy styles, **Offset swing** previews a lab-only chop that sweeps low past the right hip before rising beside the shoulder. **Slow pull** adds 0–400 ms at the low point. The 400 ms windup slows the backswing. The hips turn first, then the chest and hands pull while the axe head keeps drifting back. With the 200 ms pull, **J Drive** and **0 Leap** take about 4.05 s, **9 Triple** takes about 3.92 s, the two-hit combo takes about 3.07 s, the solo end-grip swing takes 2.02 s and the remaining overhead studies take 1.8 s. Gameplay still takes 1,200 ms. To inspect the low-left finish, set **Target range** to 2.8 and pause near frame 80.

- Press **A / D / W / S** to play left, right, overhead or stab. **Space** pauses or resumes, **R** restarts and **Right arrow** advances one animation frame at 60 Hz, skipping any remaining hitstop. Right-drag to orbit and scroll to zoom.
- Drag a phase slider to restart with the new duration. The timeline marks phase boundaries. The gold marks show the start of the underhand and, in **9 Triple**, **0 Leap** and **J Drive**, the jumping overhead. The sliders adjust the opening slash. The frame and contact clocks exclude hitstop. Try **0.25×** speed and compare the default **2 m** range with **2.8 m** to check how far each swing reaches. The trail follows the axe tip and turns gold on contact. The actual damage check sweeps the head and both edges.
- **Save** stores the slow pull duration, the four directional timing profiles and the separate end-grip timings in `user://greataxe_lab.cfg`. **Load** restores the saved profiles. **Reset** restores the selected attack. Swing style, staging, playback, camera kick, hitstop and stagger are temporary preview controls. They never affect a co-op session.
- To adopt a preset, copy its six millisecond values into [the matching attack profile](player/attack_timing.gd). The four gameplay defaults each total 1,200 ms. Keep that total for the existing inventory cooldown. Test with `tests/combat_lab.gd` and `tests/weapon_contact.gd` before sharing a change.

The greataxe overhead uses an original [Blender control animation](tools/overhead/README.md). [Watch the chop](docs/screenshots/greataxe-overhead.mp4) at full speed, then at half speed on a hit and a miss. The lead foot advances within the stance while the rear foot and player collision body stay in place.

#### Directional attacks

Equip a weapon, close the inventory and aim with the camera. All three classes can try these four attacks with every weapon set.

| Input | Attack |
| --- | --- |
| **D** + left-click | Swing from left to right |
| **A** + left-click or left-click while standing still | Swing from right to left |
| **W** + left-click | Strike overhead |
| **S** + left-click | Stab forward in place |

The direction locks when you click. On a diagonal, the sideways key takes priority. You stop immediately, even when sprinting. When the weapon returns to its ready stance, you move in the direction currently held. Release the movement keys during the attack to stay still. Each attack hits at most one enemy and returns to the ready stance. Switching weapons mid-attack cancels the strike and keeps the remaining cooldown. Stow your gear or empty both hands to punch again.

[Hear two misses and two imp hits](docs/screenshots/melee-sounds.mp4). Miss a punch or sword attack to hear one of 15 swing sounds. Hit a Demon Imp in Combat Practice to hear the flesh impact, including on the killing blow. The raider’s cuirass and helmet alternate between two metal impact sounds. The blow that knocks the helmet off still rings. A later hit to the exposed head sounds like flesh.

Equip a sword, dagger or greatsword and close the inventory to hear its draw. Press **H** to stow it silently and **H** again to hear the matching draw. Dual daggers play one cue when drawn together. Nearby players hear these [combat sounds](assets/audio/combat) in 3D. Adjust **Sound effects** in Settings.

With **Gore** on, equip a sword in Combat Practice and land a side swing with **A** or **D** and left-click. Blood follows the swing, leaves a wet cut on the struck part and splatters on the floor. Swords, axes and daggers collect blood separately for up to eight damaging hits per blade. Stains last until the scene resets. Misses, sweeps and deflected hits leave the blade clean.

A lethal side swing or overhead cut can sever the arm, leg or head it strikes. Try **W + left-click** for a finishing blow to the head. Severed pieces drip as they move and leave a small puddle when they settle. In co-op the host confirms the struck part. Each player’s game simulates the fall and splashes locally.

A killing blade swing across the throat or lower head cuts the jugular and leaves the head attached. Higher hits can still decapitate. Try **W + left-click** with an arming sword from about **1.4 metres** away. The exact contact depends on your height and the enemy’s pose.

The [spray](docs/screenshots/jugular-spray.jpg) can stain a player’s face, clothing or [armor](docs/screenshots/jugular-plate.jpg) within **two metres** of the wound. A droplet has to reach the player. Open **I** to see the [marks in the inventory portrait](docs/screenshots/jugular-inventory.jpg). The marks are cosmetic and clear when you turn Gore off or reload the scene.

[Impact](docs/screenshots/gore-hit.jpg) · [Angled cut](docs/screenshots/gore-cut.jpg) · [Bloodied sword](docs/screenshots/gore-blade.jpg) · [Raider](docs/screenshots/gore-body.jpg) · [Puddle](docs/screenshots/gore-pool.jpg) · [Imp](docs/screenshots/gore-imp.jpg)

Use **Sweep** (default **Q**) in sword range to sweep a raider or imp off its feet. The sweep interrupts the enemy without dealing damage. A gold ring fills clockwise over **two seconds** above the fallen enemy. While **PRONE** is visible, start **W + left-click** to land a **20 HP** critical overhead. You or a teammate can finish the combo. The blade must connect, but it can land after the ring fills. Only the first successful critical uses the opening. Another sweep cannot extend it.

To inflict **Bleed**, land **S + left-click** while the enemy is still prone. The sword angles down for the stab. It deals the usual 10 damage, then 2 damage every second for six seconds, even after the enemy stands up. A countdown shows the remaining duration. With Gore enabled, droplets collect in a growing pool and leave a trail as the enemy moves. A second prone stab restarts the six seconds without stacking damage. The overhead opportunity stays open until used or expired.

[Prone stab](docs/screenshots/prone-stab.png) · [Bleed after recovery](docs/screenshots/bleeding.png) · [Prone timer](docs/screenshots/prone.png) · [Critical hit](docs/screenshots/critical.png)

In co-op **Combat Practice**, walk eight metres straight ahead from spawn to find a stationary practice raider. The [raider’s health bar](docs/screenshots/party-health.png) appears in the upper right for everyone, even before the first hit. It hides on defeat and returns at full health when the raider respawns three seconds later. The host resolves reported hits for the whole party. Teammates take no damage. Use Combat Practice solo to fight moving opponents.

[All four attacks at half speed](docs/screenshots/directional.mp4) · [Fight an imp](docs/screenshots/slash.mp4) · [Sword windup](docs/screenshots/slash.png) · [Edit the sword in Blender](tools/weapons/README.md)

#### Fighting Demon Imps

In solo **Combat Practice**, press **G** to call three hatchet imps or **T** to fight the [imp warband](#the-imp-warband). A second pack approaches from behind. The shortcuts fill up to six living imps. The clock still adds a hatchet imp every 30 seconds of active play. **R** resets the arena.

Each [Demon Imp](BEASTIARY.md) has **40 HP**, chases at **3.5 m/s** and deals **5 damage** with an unblocked hatchet strike. You can outsprint it. Check the target panel in the upper right for its range and stance.

- **Guarding** means the imp can catch a sword, axe, mace, dagger or staff on its hatchet. When it blocks, you hear a clang and your weapon bounces back. Attack from behind, sweep low or break through with a greatsword or greataxe.
- **Dodging** means the imp hops back up to 1.35 m. A long weapon can still catch it. Pin it against another imp or the edge of the arena to deny the retreat.
- Both defenses share a **2.2-second cooldown**. Follow up quickly or step out of reach once the imp commits to its chop. A punch makes it flinch without cancelling the chop.

A killing punch knocks the imp backwards. A finishing slash sends it in the direction the blade was moving. The body and weapon stay where they land until a shaman raises the imp or you leave or reset the arena. Only the original wielder can pick up the weapon.

[Pack encounter and counters](docs/screenshots/imp-combat.mp4) · [Fallen imp and hatchet](docs/screenshots/imp-defeat.png) · [Blender workflow and pack performance](tools/imp/README.md) · [Practice preview](docs/screenshots/raider.png) · [Warrior punch](docs/screenshots/punch.png)

##### The imp warband

[Watch the fight and recovery](docs/screenshots/imp-warband.mp4) · [See the three variants](docs/screenshots/imp-warband.jpg)

Press **T** for one of each, or use the number row to practice against a single opponent.

| Key | Opponent | HP | How to counter it |
| --- | --- | ---: | --- |
| **4** | Crossbow Imp | 30 | Watch for the red flash. Its aim is locked for the last quarter-second. Sidestep the bolt, dodge or block, then close in during reload. |
| **5** | Imp Shaman | 56 | Hit it or sweep it to interrupt a spell. Watch for a staff strike when you get close. |
| **6** | Imp Axeman | 80 | Step out of the two-handed chop during its 1.1-second windup. Strikes on its randomized plates ring against metal. Damage stays consistent across kits. |

Green magic restores up to **18 HP** to a wounded ally. Gold magic takes **2.5 seconds** to raise a fallen imp. Let the shaman finish to see the imp rise at **half health**, recover its own weapon and rejoin the fight. You can attack it during the pickup. A shaman can heal every six seconds and resurrect every fifteen.

#### Cinder Trial

[Watch the three attacks](docs/screenshots/cinder-king.mp4) · [See the wings](docs/screenshots/cinder-king.jpg) · [Inspect the face](docs/screenshots/cinder-king-face.jpg)

In **Combat Practice**, press **7** or run `levels/cinder_trial/trial.tscn` with **F6**. Press **Enter** at the gate for the introduction, or walk within 12 metres to wake **Gorgomoth, the Cinder King**. Moving skips the close-up. Press **R** to retry or **7** to return to practice.

Watch the three pairs of eyes open in sequence. Circle Gorgomoth to catch his gaze, then watch the brow tighten and the lip curl before a strike. A counter during **Exposed** draws a stronger flinch. The reaction leaves attack timing unchanged.

[Rebuild the model and inspect the facial rig in Blender](tools/imp/README.md#cinder-king).

| Attack | Damage before armor | How to counter it |
| --- | ---: | --- |
| King’s Reap | 36 | With target lock, double-tap **A** to dodge into the low sweep. You can also get behind him or leave the six-metre arc. |
| Worldsplitter | 46 | When he lifts the sword overhead, step sideways out of the marked lane. The fissure travels up to 16 metres. |
| Ashfall | 18 per volley | Keep moving through three wingbeats. Each marks your position. Leave the burning circles before the fire lands. |

Gorgomoth has **1,200 HP**. Strike while the gold **Exposed** bar drains to deal double damage. At half health he roars, the eclipse opens into an eye and the braziers turn violet. His attacks speed up by 12% and Ashfall targets both flanks.

The trial borrows your equipment and supplies starter gear if needed. If you carry only a torch, keep it and borrow a dagger as a Rogue or a sword as a Warrior or Mage. The trial saves no XP or equipment changes.

Victory reveals a chest. Looting awaits RPG-65. The boss is hand-placed here only, with his permanent dungeon still to come.

#### Blackpine Pass

[See the five opponents](docs/screenshots/blackpine-pass.jpg) · [Compare heights with the imp](docs/screenshots/blackpine-heights.jpg) · [Watch their attacks](docs/screenshots/blackpine-pass.mp4) · [Try a duel](docs/screenshots/blackpine-duel.jpg)

Press **8** in **Combat Practice** or open `levels/road_practice/road.tscn` with **F6**. Choose a portrait with the mouse, arrow keys or **1–5**. Drag to turn the model and scroll to inspect its face. Click an animation or press **Space** to cycle through idle, run, both attacks, hit reaction and knockdown. Hold **Shift** to inspect a pose at quarter speed.

| Key | Opponent | HP | Attacks | How to respond |
| --- | --- | ---: | --- | --- |
| 1 | Goblin | 45 | Slash, Chop | Back away from the wide cut. Sidestep the jumping chop. |
| 2 | Dire Wolf | 68 | Lunge, Snap | Dodge as the forepaws rise. Block early for the quicker low bite. |
| 3 | Bandit | 85 | Cleave, Thrust | Block the falchion as it comes over the buckler. Step sideways for the thrust. |
| 4 | Bandit Archer | 52 | Long shot, Low shot | Move when **Aim locked** appears. Close in while he reloads. |
| 5 | Giant Rat | 28 | Pounce, Nip | Face it to aim down. Leave room to retreat when it rears up. |

**Enter** starts a duel. **G** starts three rounds against the rat and goblin, the wolf, then both bandits. You recover up to 25 HP between rounds. Use **Tab** to change targets, **R** to retry or **8** to return to the Bestiary. Press **8** there to go back to Combat Practice.

During a duel, Mages can press **2** and hold left-click to [freeze an attack](docs/screenshots/blackpine-stasis.jpg) with [Stasis](#stasis). The attack resumes when you let go.

The pass uses a temporary copy of your gear and supplies a starter weapon if needed. These encounters grant no XP or loot. The [North Road](#roadside-encounters) also uses the wolf and both bandits. Wider enemy populations and patrols are tracked under RPG-93.

[Edit the rigs, attacks and contact frames in Blender](tools/road_enemies/README.md).

### Create or select a character

Open **Characters** on the main menu. Solo and co-op also open the picker when you have no active character.

1. Choose one of four empty slots. Enter a name of 1–16 characters and select **Warrior**, **Rogue**, or **Mage**.
2. Select **Review character**. Use **Body** for gender, height (160–205 cm), body fat, fitness and skin tone. **Breast size** appears only after you select **Female**. Drag to turn, scroll to zoom and select **Preview walk** to check the stride and hair in motion.
3. Choose **Face presets** to try one of eight faces and hairstyles without changing your build or skin tone. **Restore original face** returns to the face you started editing.
4. On **Face**, female characters can start from an [oval, heart, angular or round face](docs/screenshots/face-shapes.png). Adjust proportions on **Face** and **Eyes**. On **Details**, adjust [mouth width, lip fullness and lip tint](docs/screenshots/scout-lips.png), freckles, cheek warmth and scars. **Hair** offers eleven styles, seven colors and optional facial hair for male characters.
5. Choose **Edit character** to go back or **Create character** to save. Name and class are permanent. To change appearance later, open **Characters** and click **Customize** beneath a filled slot. Click the slot itself to play.

All three classes share one [player rig](tools/avatar/README.md). Warriors start broad and tall (190 cm), Rogues in between (180 cm), and Mages lean (175 cm). Fitness and body fat affect muscle definition. Underwear is red for Warriors, green for Rogues and purple for Mages. Female characters wear a matching bra. Clothes fit the selected build. Appearance leaves stats, reach and collision unchanged.

To recreate the [Scout](docs/screenshots/female-turnaround.png), start with a Rogue, select **Female**, pick the second **Skin tone** swatch and choose **Face presets → Scout**. Compare the [front and three-quarter views](docs/screenshots/scout-portrait.png) with the [Face tab](docs/screenshots/scout-editor.png), or [watch the Scout turn, blink and smile](docs/screenshots/scout-turn.mp4).

Try [Long Braid, Twin Braids, Crown Braid, Loose Waves and Ringlets](docs/screenshots/hairstyles.jpg) on the Hair tab. Hats and helmets tuck the hair away until removed. Watch the [ponytail swing with each step and lift during a fall](docs/screenshots/road-encounters/rogue-ponytail.mp4). Compare [walks and hairstyles in the studio](docs/screenshots/female-walk.mp4) or [watch all three classes in the valley](docs/screenshots/female-gameplay.mp4).

For the [full-body Veteran](docs/screenshots/veteran-body.png), start with a male Warrior, choose **Face presets → Veteran**, then set [Body](docs/screenshots/veteran-editor.png) to **190 cm**, **15% body fat** and **88% fitness**.

Godot stores each slot locally under `user://characters/`. Older saves keep your choices. Missing face shape and breast size settings default to Oval and 40%. Joining a co-op session shares your selected appearance with the party.

[Character slots](docs/screenshots/characters.png) · [Appearance editor](docs/screenshots/appearance.png) · [Facial details](docs/screenshots/facial-details.png) · [Veteran portrait](docs/screenshots/character-portrait.png) · [Watch the models turn](docs/screenshots/character-motion.mp4) · [Class defaults](docs/screenshots/classes-front.png) · [Female examples](docs/screenshots/classes-female.png) · [Back view](docs/screenshots/classes-back.png)

### Equip weapons and clothing

Press **I** to open the [inventory](docs/screenshots/road-encounters/backpack.jpg). Equipment slots sit to the left of the **9 × 8** backpack. In the preview on the right, drag to rotate, scroll over a piece to [zoom in](docs/screenshots/field-inspection.png) and right-drag to pan. Scroll back out to see the whole outfit. The same controls work on the **P** character page.

A new pack holds a sword, dagger, both staves, torch, hood, cape and leather clothes. Press **F** at the [debug chest](docs/screenshots/road-encounters/debug-chest.jpg) near the [North Road start](docs/screenshots/road-encounters/trailhead.jpg) or in Combat Practice to try all 75 pieces. Choose **In bag** to store items. Each player has independent storage. Borrowing an unearned relic lasts only for the session. Leave space for both items when switching from a pair to a two-handed weapon.

- Equip a hat, hood or helmet and tick [Hide helmet](docs/screenshots/wildfire/hidden-helmet.jpg) under its icon to show your hair. You keep the protection, condition and color. Your party sees the change and each character remembers it in `wardrobe.json`. The tailor still shows the piece while you dye it.
- Hover over an icon or focus it with the keyboard to see its [stats](docs/screenshots/field-stats.png). Every item shows its remaining durability. Weapons also show damage, melee stamina cost and the current class’s cooldown. Each armor piece shows its protection and the total you would have after equipping it. The Ranger hood is cosmetic. A cape prevents the rain penalty to stamina recovery.
- Click an item or press **Enter** to equip or remove it. You can also drag it to its matching slot or a free spot in the backpack. Headgear, handwear and footwear take 2 × 2 cells. Chest armor, pants, cape, shields and weapons take 2 × 3 cells. The torch takes 1 × 3.
- Right-click an item, press **Delete** while focused or drag it to **Drop** to leave a pouch. Light, medium and heavy armor pouches have one, two and three straps respectively. Browse dropped items beneath the backpack to see their direction and distance. Close with **I** or **Esc**, walk within two metres and press **F** to collect the named pouch.

Backpack positions, equipment and drop locations persist per character in `inventory.json`. Older saves keep valid placements. Items that no longer fit are available at the debug chest with their condition and dyes intact. Direct F6 sessions use a temporary kit. The inventory pauses solo play. In co-op the game keeps running and everyone sees your outfit. Only you see and collect your drops.

#### Placeholder weapon stats

Melee costs stamina at the start of each attack, even on a miss. Punches cost **4**, daggers **6**, swords **10**, axes and maces **12**, staves **14**, greatswords **20** and greataxes **24**. Dual wielding charges only the striking hand. Firebolts use mana.

Normal hits deal the sum of the three damage types. Both daggers use the same values. Special moves such as Trauma and helmet removal keep their own damage rules.

| Weapon | Piercing | Slashing | Blunt | Base damage |
| --- | ---: | ---: | ---: | ---: |
| Arming sword | 4 | 6 | 0 | 10 |
| Flanged mace | 0 | 0 | 12 | 12 |
| Dagger or off-hand dagger | 12 | 3 | 0 | 15 |
| Bearded axe | 0 | 8 | 2 | 10 |
| Greatsword | 2 | 7 | 1 | 10 |
| Greataxe | 0 | 7 | 3 | 10 |
| Staff or Firebolt Staff (melee) | 0 | 0 | 10 | 10 |

#### Armor condition and repair

[Compare the three conditions on Celestial plate](docs/screenshots/tailoring/condition.jpg)

Starter gear begins at **100 / 100 durability**. A hit that costs HP takes one point from each worn garment, including your hood and cape. Dodged and fully blocked hits spare clothing. [Shields](#shield-blocking) wear separately.

| Condition | Durability | Protection |
| --- | ---: | --- |
| Pristine | 90–100 | Full, with crisp edges and polished hardware |
| Normal | 31–89 | Full, with scuffed edges and worn fabric |
| Damaged | 0–30 | Lose a quarter of the piece’s rating, rounded to the nearest point with a minimum loss of one for armor |

A [damaged piece](docs/screenshots/tailoring/damaged.jpg) has an orange marker. Hover to compare its current and repaired ratings. A 40% steel chest piece still absorbs 40% on the hit that drops it to 30 durability, then absorbs 30% on subsequent hits. Garments stay usable at zero.

**I → Tailor → [Mend all](docs/screenshots/tailoring/mend.jpg) → Apply** restores the armor and clothing you wear or carry to 100 for free in the prototype. Shields and dropped gear keep their condition. **Undo mend** keeps your other edits. **Escape** discards everything in the preview.

#### Armor sets and protection

![Brigandine and Cutthroat armor, front and back with matching capes](docs/screenshots/field-armor.jpg)

Hover over a piece or focus it with the keyboard. **Hold Shift** to [preview the complete set](docs/screenshots/field-preview.png). The five matching pieces light up. Rotate or zoom while holding Shift, then release to see your own gear again. This leaves your save, damage reduction and appearance in co-op unchanged. Retrieve any dropped pieces first.

On a new character, each set occupies two backpack columns. Equip any combination of head, chest, hand, leg and foot pieces. The closed plate helms and both masked hoods hide facial hair until removed.

- [**Nightjar**](docs/screenshots/nightjar.jpg) (columns 17–18) is a second light set for Rogues and Assassins. The reinforced cowl, pointed leather shoulders and knife harness leave both hands free. Its three sheathed throwing knives are decorative. All classes can wear the set.
- **Cutthroat** (columns 3–4) pairs a masked hood with a laced leather jack, cloth wraps, breeches and soft-soled boots. It suits Rogues and Assassins. All classes can wear it. Equip both daggers and press **H** to see a sheath at each hip.
- **Brigandine** (columns 9–10) combines a kettle helm, a coat of plates riveted under cloth, steel half-vambraces, tassets and half-greaves. Turn the model to see the two straps on the inside of each arm. The metal protects the outside.

[Compare the seven refitted outfits](docs/screenshots/field-lineup.jpg) · [See four players in Highhaven](docs/screenshots/field-party.jpg) · [Watch the armor and cloaks in motion](docs/screenshots/field-armor.mp4) · [Fit another set](tools/armor/README.md)

The inventory header shows the current combined protection. The table gives full values. Each point absorbs 1% of incoming damage. The game rounds the amount absorbed to the nearest HP and leaves at least 1 HP of damage on an unblocked hit. Weight classes do not change movement speed.

| Tier | Set | Helmet | Chest | Gloves or gauntlets | Pants | Boots | Total |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Light | Robes | — | 10 | — | Locked | — | 10% |
| Light | Cutthroat | 2 | 11 | 2 | 3 | 2 | 20% |
| Light | Nightjar | 3 | 12 | 2 | 4 | 2 | 23% |
| Light | Leather | 2 | 15 | 2 | 4 | 2 | 25% |
| Medium | Iron chain mail | 3 | 20 | 3 | 6 | 3 | 35% |
| Medium | Brigandine | 4 | 22 | 4 | 7 | 3 | 40% |
| Medium | Iron scale mail | 4 | 25 | 4 | 8 | 4 | 45% |
| Heavy | Oriental (samurai) | 5 | 30 | 5 | 10 | 5 | 55% |
| Heavy | Iron plate | 6 | 35 | 6 | 12 | 6 | 65% |
| Heavy | Steel plate | 7 | 40 | 7 | 14 | 7 | 75% |
| Heavy | Celestial | 8 | 40 | 7 | 15 | 8 | 78% |
| Heavy | Infernal | 7 | 42 | 8 | 14 | 7 | 78% |
| Heavy | Death | 8 | 39 | 8 | 14 | 9 | 78% |

**Robes** return any equipped pants to the backpack and lock the leg slot until you remove or replace the robes. If the pants cannot fit, the swap leaves the current outfit intact. You can still wear a helmet, gloves or gauntlets, and boots from any set with robes.

#### Very Rare armor

[Compare all three with Nightjar light armor](docs/screenshots/relics/armory.jpg)

| [Celestial](docs/screenshots/relics/Celestial.jpg) | [Infernal](docs/screenshots/relics/Infernal.jpg) | [Death](docs/screenshots/relics/Death.jpg) |
| --- | --- | --- |
| ![Silver winged plate with pale stones](docs/screenshots/relics/Celestial.jpg) | ![Blackened plate with a horned helm](docs/screenshots/relics/Infernal.jpg) | ![Dark plate with ribbed chest and skull visor](docs/screenshots/relics/Death.jpg) |
| Small inlaid stones give off a faint light. | A few embers rise from the armor. | Raised ribs and an ivory-colored visor catch the light. |

To try all three, open **Combat Practice → I → [Try relics](docs/screenshots/relics/trial.jpg)**. Choose a set below the backpack, mix pieces and dyes, then close the inventory to fight. **Set condition** changes every borrowed garment to [Damaged](docs/screenshots/relics/borrowed-wear.jpg) (20), Normal (60) or Pristine (100). It leaves your own kit untouched. XP and loot pause while the kit is on loan. **End trial** restores the original inventory, including dropped gear. Leaving the arena also returns the loan.

Each XP-paying defeat in Combat Practice or against the co-op raider gives each player one personal roll. Each family has a **1 in 500** chance. A win selects a piece you have yet to find with 18–100 durability. A completed family gives no more drops. Revived imps grant no second reward.

Look for the purple [pouch marker](docs/screenshots/relics/pickup.jpg) near the enemy and press **F** within two metres. Check **I** for direction and distance. [Very Rare gear](docs/screenshots/relics/details.jpg) has a violet border. Finds, including uncollected pouches, belong to the character who rolled them.

#### Ranger leather

Equip the five leather pieces in the first pair of backpack columns for **25% protection**. Drag the preview to see how the layered shoulders, belt, gloves, knee guards and boots fit your character. Swap the helmet for the **Ranger hood** to leave **23% protection**. Older saves keep the same items. The old wide-brimmed hat becomes the hood.

[Original Ranger fitting study](docs/screenshots/ranger-comparison.jpg) · [Current outfits](docs/screenshots/field-lineup.jpg)

#### Cloaks

Rain [beads on exposed skin](docs/playtest.md#wolves-and-rain). A visible hood or helmet shelters your head. A cape alone leaves your face exposed, as does hiding the head item in your inventory. Skin dries gradually under shelter.

Equip the cape in **Back** to stay dry. Outdoors in the rain, an uncovered player becomes [Soaked](docs/screenshots/tailoring/soaked.jpg). Stamina recovers at **14 instead of 20 points per second**. Any [cape](docs/screenshots/tailoring/tooltip.jpg) prevents this, even when damaged. Remove it in the rain to reapply the penalty. Enter the inn or cave, or wait for the rain to stop, to clear it.

Open **I → Tailor** or press **T** over clothing in the bag or on your character. Turn the model to check the fit. Use the slot buttons and arrows to try other pieces without equipping them.

- [Short](docs/screenshots/tailoring/Short.jpg) reaches the thighs and [Medium](docs/screenshots/tailoring/Medium.jpg) reaches the calves. Both stir in the breeze. [Long](docs/screenshots/tailoring/Long.jpg) trails on the ground and hardly moves in the wind.
- Each cut, hood and armor piece shares eight dyes. Choose Crimson, Amber, Moss, Teal, Indigo, Plum, Ivory or Charcoal. **Match outfit** uses the selected dye on all displayed clothing. **Original** restores the piece's own palette. The original cape follows the chest piece, including [existing crests](docs/screenshots/field-crests.jpg). Nightjar, the rare sets and all dyed capes use plain cloth.
- **Apply** saves colors, length and any requested repairs. Previewing a condition alone never alters durability. Changes in a travel kit last for that trip. Other players see your equipped choices, including after a host change.

Sprint, turn sharply, crouch and stop. The shoulders stay pinned as the cloth moves around the legs and settles. Out in the valley, gusts catch the folds. Back up to a village wall or turn beside a tree to see the hem slide over it. Press **H** to stow a greatsword, greataxe, staff or shield and watch the straps and fabric move together. Each co-op client simulates the cloth locally. It adds no armor or movement penalty.

[Arming sword](docs/screenshots/sword.png) · [Inventory](docs/screenshots/field-stats.png) · [Clothing fit](docs/screenshots/field-inspection.png) · [Picking up a drop](docs/screenshots/pickup.png)

### Shield blocking

Equip a sword, axe or mace, then click either shield in the inventory. Hold **right mouse** to block. The HUD shows the active shield rating and remaining durability. Release the button to lower the shield and lose its protection immediately. Press **H** to stow your gear and use an ordinary guard.

| Guard | Damage reduction | Starting durability | HP lost to a 10 HP hit without body armor |
| --- | ---: | ---: | ---: |
| No block | 0% | — | 10 |
| Ordinary block | 50% | — | 5 |
| [Wooden round shield](docs/screenshots/roundshield-stats.png) | 90% | 100 | 1 |
| [Metal heater shield](docs/screenshots/shield-stats.png) | 98% | 100 | 0 |

Body armor absorbs damage first. Blocking reduces the remaining damage, rounded to the nearest whole HP. For example, a steel breastplate absorbs 40 of a 100 HP hit. A wooden shield then reduces the remaining 60 to 6 HP. Each hit blocked with a drawn shield costs one durability, even if it causes no HP loss. Holding guard, dodging a hit and taking an unblocked hit cost no durability. The last point still protects you. A broken shield prevents blocking while drawn, so swap it, remove it or stow your gear. Repairs are planned for RPG-94.

Durability stays with each item through swaps, drops and reloads. Saves from before shield wear was introduced start with both shields at full durability.

### Preview the loot chest

Open `levels/loot_chest_preview.tscn` and press **F6**. The chest sits beside the player. Press **L** to open or close it, including halfway through a swing. Walk around it to check the hinges, golden glow and rising pixie dust.

[Watch the preview](docs/screenshots/loot-chest.mp4) · [Inspect the open chest](docs/screenshots/loot-chest.png) · [Blender source](tools/loot/loot_chest.blend)

Instance `loot/loot_chest.tscn` with its origin on the ground. Call `set_open(true)` to lift the lid or `set_open(false)` to lower it. The coins and gems are decorative. RPG-65 covers loot interaction and multiplayer access.

### Play together (2–4 players)

1. All players open **Co-op Lobby** on the same game version. Choose a character if prompted. Use **Change** to switch slots before hosting or joining.
2. The host chooses **Host** and selects **Create lobby**. Leave **Automatic port forwarding (UPnP)** enabled for internet play.
3. Wait for the **Internet** address, then select **Copy invite**. Send the same invite privately to up to three guests. For the same network choose **Local**, or choose **This PC** for multiple instances on one computer.
4. Each guest selects **Join**, pastes the full invite into the masked field and selects **Join lobby**. Use **Cancel connection** to stop waiting.
5. With one to three guests in the [roster](docs/screenshots/playtest/lobby.jpg), choose **Combat Practice** for the shared sparring raider or **The North Road** to start at the southern trailhead with a common world seed. The host can also use **Visit Tavern** to start in [a sanctuary](#the-three-sanctuaries). Each player controls one character and camera.
6. Check the [party loading screen](docs/screenshots/party-loading.jpg). Each portrait has its own progress bar. Percentages track completed work, so preparing lighting can take longer than building a street. A green **Ready** means that player has drawn the first view. The host releases the party when everyone is ready. [Watch a four-player launch](docs/screenshots/party-loading.mp4).

Press **Esc** during loading to leave. If a guest disconnects, the remaining party can continue. If every guest leaves, the host returns to the lobby. A guest who stops making progress for 90 seconds can time out once the host is ready. If the host leaves before play, guests return to setup. [Host migration](#host-migration) applies once play starts.

During play the party panel shows each teammate’s portrait, class, subclass, activity, distance and direction. Class symbols identify [nearby teammates](docs/screenshots/party-health.png) when they stand close together. New players can join only in the lobby. If a guest leaves during play, the others keep playing. If the last guest leaves, the host returns to the waiting lobby. Closing the lobby before launch disconnects all guests.

The host controls admission and scene changes. Each client reports its own character movement. Invites contain the host's IPv4 address, UDP port and session code. Use this prototype with trusted friends. The connection is unencrypted.

Each player who enables [UPnP](https://docs.godotengine.org/en/stable/classes/class_upnp.html) requests one UDP mapping and removes it on normal exit. The requested lease is 24 hours, with a permanent mapping fallback for routers that require it. After a crash, check the router for a leftover rule. If the router cannot map the port, local invites still work. Firewalls and upstream NAT can prevent internet connections even if mapping succeeds. There is no relay.

[Watch four players join and use a portal](docs/screenshots/party-preview.mp4) (19 seconds) · [Lobby setup](docs/screenshots/lobby.png) · [Full party](docs/screenshots/playtest/lobby.jpg) · [Party HUD](docs/screenshots/coop.png)

#### Host migration

The lobby labels one guest [**Backup host**](docs/screenshots/backup-host.jpg). For internet parties, guests willing to host can check **Allow UPnP for backup hosting** before joining. The host prefers a guest with a confirmed mapping, then uses join order. On a LAN you can leave this off. Each guest receives the backup’s address and a private rejoin ticket.

If the host quits or crashes during play, wait through [Host migration in progress](docs/screenshots/host-migration.jpg). Detecting a crash takes a few seconds. The game freezes while the backup reconnects the party. Your character, equipment, camera and open menus stay in place. The new host restores the last synchronized raider, rewards, tavern orders and town clock. An attack that the old host never confirmed may need repeating.

[Watch the party switch hosts at the Amber Hart](docs/screenshots/host-migration.mp4) (8 seconds). A lone survivor can keep playing. If a guest cannot reconnect, the new host continues with the reachable players. The disconnected guest returns to setup after a timeout and needs a fresh lobby invite. Choose **Leave party** to stop waiting.

### From a fresh clone

```sh
git clone https://github.com/crazyrobban/asymetriskt_rpg.git
cd asymetriskt_rpg
godot --version
godot --headless --path . --import
godot --path .
```

Run `godot --headless --path . --fixed-fps 60 --script tests/smoke.gd` to check menu navigation, blocking against simulated hits, movement, camera-relative steering, and respawning. Omit `--headless` to exercise mouse orbit as well.

These local tests use temporary character saves and separate Godot processes. Multiplayer tests run without requesting a router mapping.

| Command | Checks |
| --- | --- |
| `godot --headless --path . --script tests/settings.gd` | Check the effects preview, Apply, Cancel, display rollback, shadows, volume and persistence across restarts |
| `godot --path . --audio-driver Dummy --script tests/armor_finishes.gd` | Render every piece with eight dyes, three conditions and the three Very Rare effects. Run with a display. |
| `godot --path . --audio-driver Dummy --script tests/world_effects.gd` | Measure sharpening at 0, 50 and 100, check light spill and compare HUD pixels. Repeat with `--rendering-method forward_plus --rendering-driver vulkan` for FSR and the isolated bloom regression. Append `-- --full-hd` for 1080p. |
| `godot --headless --path . --script tests/graphics_drivers.gd` | Check driver filtering, pending changes, startup settings and recovery. Omit `--headless` to test the installed graphics drivers. |
| `godot --path . --audio-driver Dummy --script tests/frame_limits.gd` | Measure FPS in the solo level with VSync off and on. Run on a display above 30 Hz without forced frame timing. |
| `godot --headless --path . --script tests/upscaling.gd` | Load invalid and unsupported FSR presets. Repeat on OpenGL to check the disabled selector. |
| `godot --path . --audio-driver Dummy --rendering-method forward_plus --rendering-driver vulkan --script tests/upscaling.gd -- --full-hd` | Check the actual 3D buffers, compare HUD pixels across presets and restore the original resolution and MSAA. Omit `-- --full-hd` on smaller displays. |
| `godot --headless --path . --script tests/fire_audio.gd` | Measure fire and fountain loops, distance, mute and release in real time |
| `godot --headless --path . --fixed-fps 60 --script tests/weather.gd` | Check 40 forecasts, wet terrain, shelter, cape changes and stamina recovery |
| `godot --headless --path . --fixed-fps 60 --script tests/rain_street.gd` | Check gate and awning cover, rain outside, puddles and clothing on near and distant residents. |
| `godot --headless --path . --fixed-fps 60 --script tests/firebolt.gd` | Check the staff, targeting, collision, cooldown, mana, sheathing and interruptions. |
| `godot --headless --path . --script tests/firebolt_party.gd -- 4` | Check both Mages, personal mana and a single shared hit per bolt. |
| `godot --path . --fixed-fps 60 --audio-driver Dummy --script tests/wildfire.gd` | Check crop colour, spread, burns, water, regrowth, defeat and travel. Run headless for simulation only. |
| `godot --path . --fixed-fps 60 --audio-driver Dummy --script tests/fire_weather.gd` | Ignite five successive plots, interrupt a sixth with rain, return to a smoking trunk and compare oak silhouettes in the wind. |
| `godot --headless --path . --script tests/wildfire_party.gd -- 4` | Cast while the host is away, then compare the last scorched row after rain. Repeat with `-- 2` for a host cast. |
| `godot --headless --path . --fixed-fps 60 --script tests/road_encounters.gd` | Compare 96 seeds. Sneak up on a wolf, fight, return and visit empty and guarded camps. |
| `godot --headless --path . --fixed-fps 60 --script tests/wolf_hunt.gd` | Test wolf sight, sleep, circling, pounces, sidesteps and blocked leaps. |
| `godot --headless --path . --script tests/pursuit_party.gd -- 2` | Kite a wolf across its old boundary, switch targets and escape together. |
| `godot --headless --path . --fixed-fps 60 --script tests/rain_exposure.gd` | Check skin exposure, drying, hidden hoods and crystal steam. |
| `godot --headless --path . --script tests/encounter_party.gd -- 4` | Fight a wolf while the host is away. Use `-- 2` to have the host join in. |
| `godot --headless --path . --script tests/camp_party.gd -- 4` | Observe one archer hit across the party, then draw pursuit away from a guest. Also works with `-- 2`. |
| `godot --headless --path . --script tests/host_migration.gd -- 3 encounters` | Lose the host at a camp and check kills and injuries on both remaining peers. |
| `godot --headless --path . --script tests/host_migration.gd -- 3 wildfire` | Lose the host while a field is burning and check the new host keeps the fire. |
| `godot --headless --path . --fixed-fps 60 --script tests/mana.gd` | Check recovery timing, repeated casts, interrupted channels and the HUD. |
| `godot --headless --path . --fixed-fps 60 --script tests/river_weather.gd` | Check wading, drying, river audio, rain, underwater effects and equipment changes. |
| `godot --headless --path . --fixed-fps 60 --script tests/churches.gd` | Walk into and out of all three churches in both orientations. |
| `godot --path . --fixed-fps 60 --audio-driver Dummy --script tests/firelight.gd` | Check flame placement and measure the movement of the red pennant. |
| `godot --headless --path . --script tests/north_road_party.gd -- 4` | Start at the trailhead, compare the seed and spawns, change menus and check independent controls. |
| `godot --headless --path . --script tests/weather_party.gd -- 2` | Share a forecast between the inn and the street |
| `godot --headless --path . --script tests/weather_party.gd -- 4` | Check four players, local exposure and a dyed hood and cape during transitions |
| `godot --headless --path . --fixed-fps 60 --script tests/north_road.gd` | Check 64 seeds and three generated layouts, compare every terrain seam, then traverse all eight terrain sections and both bridges in both directions while tracking camps, vendors and dropped gear |
| `godot --headless --path . --fixed-fps 60 --script tests/survey.gd` | Follow a question mark, stream the region out, return and replay the seed. |
| `godot --headless --path . --fixed-fps 60 --script tests/inns.gd` | Open both sides of the doors, order and throw mugs in all three towns. |
| `godot --headless --path . --fixed-fps 60 --script tests/barns.gd` | Check open and locked barns, partial withdrawals, re-entry and spare gear. |
| `godot --headless --path . --fixed-fps 60 --script tests/vault.gd` | Check both sides of fences, headroom, blocked landings and Rogue jumps. |
| `godot --headless --path . --fixed-fps 60 --script tests/ui_scale.gd` | Check the fixed menu, HUD anchors and inventory clicks at all four scales. |
| `godot --headless --path . --script tests/vault_party.gd -- 3` | Observe both classes vault from a third player’s view. |
| `godot --headless --path . --script tests/barn_party.gd -- 2` | Compete for a chest with a distant host and verify separate travel kits. |
| `godot --headless --path . --script tests/host_migration.gd -- 3 barns` | Lose the host during a search. Check that the lock releases and claimed loot stays taken. |
| `godot --headless --path . --fixed-fps 60 --script tests/market.gd` | Check vendor positions, civilian clothing, displays, side access and greeting clearance across four town seeds |
| `godot --headless --path . --fixed-fps 60 --script tests/streaming.gd` | Check section limits, memory, rapid reversals, dropped gear, river effects, town services, respawn and interrupted builds |
| `godot --headless --path . --fixed-fps 60 --script tests/cave.gd -- --seed=681` | Check 64 cave layouts, traverse the cave, rotate the camera near walls and equip the torch |
| `godot --headless --path . --fixed-fps 60 --script tests/byways.gd` | Check 64 seeds, four generated layouts, 24 junction approaches, map controls, scenery access, all 13 passes and Highhaven’s safe boundary. Travel both side roads and their connecting paths in both directions |
| `godot --headless --path . --fixed-fps 60 --script tests/sanctuaries.gd` | Check solo entry, rerolls, lighting, worker animations, wound care, the vigil, the funeral procession and crows |
| `godot --headless --path . --fixed-fps 60 --script tests/sanctuary_routes.gd` | Check 14 layouts for blocked paths, workstations, arrivals and the approach to each tavern door. Append `-- 250` for 250 more seeds. |
| `godot --headless --path . --script tests/sanctuary_party.gd -- 2` | Start in Highhaven, split the party between towns, compare the moving water carrier and startle a crow as a guest. |
| `godot --headless --path . --script tests/sanctuary_party.gd -- 3` | Repeat with three players starting in Ashwick. |
| `godot --headless --path . --script tests/sanctuary_party.gd -- 4` | Repeat with four players starting at Dunmourn’s gate. |
| `godot --headless --path . --fixed-fps 60 --script tests/tavern.gd -- --seed=667` | Walk from the street, reach all free chairs, order, check hand contact and clothing motion, toast, leave during a pour, return for the mug and reroll. Repeat with seed 669 for the opposite side. |
| `godot --headless --path . --fixed-fps 60 --script tests/tavern_pacing.gd -- --seed=667` | Check the door, camera, order, seat, drink, exit and restoration of viewport settings. [Use a display](#the-amber-hart) for frame times. |
| `godot --path . --disable-render-loop --audio-driver Dummy --script tests/tavern_portrait.gd` | Check Astrid’s and Maren’s eyelids from 28 angles in four expressions each. |
| `godot --headless --path . --script tests/tavern_party.gd -- 2` | Move and look independently, contest a seat, order a round with the host outside Highhaven, recover a private pouch and disconnect. |
| `godot --headless --path . --script tests/tavern_party.gd -- 3` | Pause host networking for eleven seconds during arrival, then serve a round and share a table. |
| `godot --headless --path . --script tests/tavern_party.gd -- 4` | Serve four separate mugs, drink together and release the departing guest’s chair and order mid-round. |
| `godot --headless --path . --fixed-fps 60 --script tests/world.gd` | Generate three valleys, replay seeds, check reflections and obstacles, then verify surface sounds, fading tracks, wading ripples and dry bridge crossings |
| `godot --headless --path . --fixed-fps 60 --script tests/escape_menu.gd` | Pause, Settings, interrupted display previews, Resume and Quit. Omit `--headless` to check mouse capture. |
| `godot --headless --path . --fixed-fps 240 --script tests/crowd.gd` | Lethal strike in a group, single-hit swings, health bar fallback and retargeting between physics ticks |
| `godot --headless --path . --fixed-fps 60 --script tests/target_lock.gd` | Acquisition, switching, camera, orbit radius, approach, retreat, dodge, directional hits and release |
| `godot --headless --path . --fixed-fps 60 --script tests/dodge.gd` | Double taps, stamina, class poses, saved Mage perk, collision and evasion |
| `godot --headless --path . --fixed-fps 60 --script tests/progression.gd` | Enemy rewards, thresholds, carryover, separate characters, restart and damaged save protection |
| `godot --headless --path . --fixed-fps 60 --script tests/subclasses.gd` | All eight choices, level boundaries, simultaneous confirmations, damaged records and restarts |
| `godot --headless --path . --fixed-fps 60 --script tests/subclass_menu.gd` | Preview, live unlock, mouse and keyboard confirmation, cancellation, interrupted saves, HUD and slot portraits |
| `godot --headless --path . --script tests/subclass_party.gd -- 4` | Shared XP, independent subclass saves, party labels and host handoff. Use `-- 2` or `-- 3` for smaller groups. |
| `godot --headless --path . --fixed-fps 60 --script tests/hud.gd` | Resources, weapon and shield condition, skill readiness, movement hints and party name placement |
| `godot --headless --path . --fixed-fps 60 --script tests/journal.gd` | Character pages, equipment links, preview isolation, pause and mouse controls |
| `godot --headless --path . --fixed-fps 60 --script tests/skill_slots.gd` | Q/E drag, click and keyboard assignment, swapping, clearing, saves, F interaction and H draw |
| `godot --headless --path . --fixed-fps 60 --script tests/dimension_door.gd` | Mage restriction, aim, elevation, wheel, overlap, thin obstacles, movement lock, mana and cancellation. Omit `--headless` to test captured mouse events. |
| `godot --headless --path . --fixed-fps 60 --script tests/stasis.gd` | Mage restriction, aim, range, cover, frozen swing and skeletal poses, mana, interruptions and boss immunity. |
| `godot --headless --path . --script tests/stasis_party.gd -- 2` | Shared holds, independent controls and release. Repeat with `-- 4` to check non-Mage requests. |
| `godot --headless --path . --script tests/door_party.gd -- 2` | A Mage prepares a spell from the book while a Rogue travels both ways. Check re-entry protection and closing both doors from the Skills page. |
| `godot --headless --path . --fixed-fps 60 --script tests/movement.gd` | Rogue jumps, V walk toggle, C toggle, sneak poses, speed and detection range for each class |
| `godot --headless --path . --fixed-fps 60 --script tests/climbing.gd` | Rogue controls, wall jump timing, obstructed roofs, retries, menus and landings. Add `-- --rooftops` to check the start shortcut and exit. |
| `godot --headless --path . --fixed-fps 60 --script tests/climbing_pose.gd` | Hand, knee and boot placement at three heights with weapons and armor |
| `godot --headless --path . --fixed-fps 60 --script tests/climbing_routes.gd` | Highhaven’s market, both Dunmourn layouts, camera clearance and a reroll while hanging |
| `godot --headless --path . --script tests/climbing_audio.gd` | Check the five climbing sounds in real time, including distance, volume, mute and silence while hanging. |
| `godot --headless --path . --script tests/climbing_party.gd -- 4` | Check grips, animation, sound and independent cameras in Highhaven with 2 or 4 players. Use 3 for Dunmourn. |
| `godot --headless --path . --fixed-fps 60 --script tests/locomotion.gd` | Foot sliding, toe roll, gait timing, arm swing, planted turns, slopes, stops and quick restarts across three builds |
| `godot --headless --path . --script tests/footsteps.gd` | Real-time footstep cadence, SFX mute, silence at rest and in the air, and nearby versus distant co-op audio |
| `godot --headless --path . --script tests/combat_audio.gd` | Real-time mixer checks for blade draws, SFX mute, armor, exposed heads, misses, imp hits, killing blows, cancellation and Trauma |
| `godot --headless --path . --fixed-fps 60 --script tests/attacking.gd` | Punches, misses, cooldowns, guard transitions and raider defeat |
| `godot --headless --path . --fixed-fps 60 --script tests/trauma.gd` | Dagger head contact, five-second timer, refresh, pink meter, exact threshold and Bleed deaths |
| `godot --headless --path . --fixed-fps 60 --script tests/helmet.gd` | Mace knockoff, armored body, exposed head and weapon reach across class and height settings |
| `godot --headless --path . --fixed-fps 60 --script tests/jugular.gd` | Lethal throat cuts, intact raider and imp heads, spray range, moving armor, inventory portrait and local Gore setting |
| `godot --headless --path . --fixed-fps 60 --script tests/gore.gd` | Misses, blade stains, angled wounds, floor splatter, dismemberment, shared imp meshes, puddles and the local Gore setting |
| `godot --headless --path . --fixed-fps 60 --script tests/bleeding.gd` | Prone stabs, six damage ticks, particles, refresh, lethal hits and standing stabs |
| `godot --headless --path . --fixed-fps 60 --script tests/reaction.gd` | Sweep, two-second window, late contact, missed follow-up, recovery and lethal critical |
| `godot --headless --path . --script tests/party.gd -- 2` | Local HUD identity, shared XP and level-ups, replicated armor and cloak crests, independent targeting, guest finishing blow, shared dismemberment, jugular cuts and player splatter, shared critical, Bleed, respawn, guest helmet removal, host dagger strike, shared health bar, Trauma effects, growth, expiry, death and reset |
| `godot --headless --path . --fixed-fps 60 --script tests/arsenal.gd` | Check planted feet, arm continuity, grips, breathing, parries, crouch transitions and recovery with 12 weapon sets on all classes and both body types at both height limits |
| `godot --headless --path . --fixed-fps 60 --script tests/combat_lab.gd` | Greataxe combo, timings, local presets, hit and miss feedback, slow motion and frame stepping |
| `godot --headless --path . --fixed-fps 60 --script tests/weapon_contact.gd` | Check movement lock, contact and single-hit damage for 68 directional attacks, including both hands of each paired set |
| `godot --headless --path . --fixed-fps 60 --script tests/weapon_stances.gd` | Draw and sheathe the sword, mace and dagger, check idle poses and recovery, then punch with the weapon stowed |
| `godot --headless --path . --fixed-fps 60 --script tests/sword.gd` | Four sword paths, movement and direction locks, free hand clearance, damage, misses, switching weapons and knockback |
| `godot --headless --path . --fixed-fps 60 --script tests/road_animations.gd` | Check the five rigs, 30 clips, loop seams, foot plants, flinches, bite, sword and bow timing |
| `godot --headless --path . --fixed-fps 60 --script tests/road_enemies.gd` | Inspect the Bestiary, duel all five foes and check sidesteps, low strikes, arrows, cover, pause, recovery and gauntlet retries. Repeat with `--fixed-fps 10` to stress back and retry during scene changes |
| `godot --headless --path . --fixed-fps 60 --script tests/demon_imp.gd` | Timed spawns, pausing, imp animations, hatchet contact, blocking and defeat |
| `godot --headless --path . --fixed-fps 60 --script tests/imp_combat.gd` | Pack pursuit, shared mesh, hitbox, guard, weapon recoil, backstep, great weapons, flanking and ledges |
| `godot --headless --path . --fixed-fps 60 --script tests/imp_ragdoll.gd` | Killing punches, simulated sideways swings, hatchet release, pausing and frozen remains |
| `godot --headless --path . --fixed-fps 60 --script tests/imp_warband.gd` | Practice shortcuts, randomized armor, two-handed contact, crossbow aiming, cover, block, dodge and bolts in flight |
| `godot --headless --path . --fixed-fps 60 --script tests/imp_shaman.gd` | Healing, interruptions, contested resurrection, weapon pickup around obstacles, half health, resumed attacks and single XP credit |
| `godot --headless --path . --fixed-fps 60 --script tests/cinder_king.gd` | Isolated placement, practice entry, rig, wake, pause, defeat, chest, retry and save isolation |
| `godot --headless --path . --fixed-fps 60 --script tests/cinder_face.gd` | Check all six eyes during the reveal, the warning expressions, gaze, directional flinches and sword stability. |
| `godot --headless --path . --fixed-fps 60 --script tests/cinder_attacks.gd` | Blade contact, fissure, volleys, cover, block, dodge, fury and cancellation. Also try `--fixed-fps 30` with `-- 30` after the script, or 120 for both. |
| `godot --headless --path . --fixed-fps 60 --script tests/cinder_duel.gd` | Fight with all three classes using player inputs and check pursuit against sprinting opponents |
| `godot --headless --path . --fixed-fps 60 --script tests/shields.gd` | Shield armor, durability, breakage, swaps, drops, legacy saves and slot isolation |
| `godot --headless --path . --fixed-fps 60 --script tests/raider.gd` | Raider detection, chase, damage, blocking, dodging and escape |
| `godot --headless --path . --fixed-fps 60 --script tests/relics.gd` | Drop odds, one payout per enemy, trial kit isolation, pouch pickup and per-character ownership |
| `godot --headless --path . --fixed-fps 60 --script tests/equipment_codes.gd` | Check every garment pair, weapon slots, dropped items and saved equipment |
| `godot --headless --path . --fixed-fps 60 --script tests/armor_wear.gd` | Check armor wear, protection thresholds, co-op tooltips, mending and failed saves |
| `godot --headless --path . --fixed-fps 60 --script tests/tailoring.gd` | Use mouse and keyboard to try dyes, cancel edits and reload saved pieces |
| `godot --headless --path . --fixed-fps 60 --script tests/cloak_lengths.gd` | Measure hem height, ground contact, wind response and weapon clearance for three cuts |
| `godot --headless --path . --fixed-fps 60 --script tests/cloak.gd` | Shoulder pins, wind, body and scenery contact, weapon draws and stows, rolling, slopes, settling, frame rates and respawns |
| `godot --headless --path . --fixed-fps 60 --script tests/loot_chest.gd` | Chest scale, floor contact, visibility, glow, rising dust and reversible lid motion |
| `godot --headless --path . --fixed-fps 60 --script tests/fitted_armor.gd` | Armor clearance on twelve body variants and 2,016 animated poses, mixed slots, cape attachment and impact marks in the inventory preview |
| `godot --headless --path . --fixed-fps 60 --script tests/armor_collection.gd` | Measure fitted clearances across 24,192 poses for twelve outfits. Check mixed sets, half-vambrace coverage, mask clearance, visors and the moving robe hem |
| `godot --headless --path . --fixed-fps 60 --script tests/armor.gd` | Twelve full sets, mixed gear, cloak icons, read-only set previews, zoom and pan, robe lock, damage, drops and older saves |
| `godot --headless --path . --fixed-fps 60 --script tests/inventory_grid.gd` | Item icons, tooltip placement, Shift preview, damage types, durability, grid placement, torch hand conflicts, drops and legacy saves |
| `godot --headless --path . --fixed-fps 60 --script tests/inventory.gd` | Clothing fit, equipping, pickup range, duplicates, failed saves and slot isolation |
| `godot --headless --path . --fixed-fps 60 --script tests/landscape.gd` | Check seeded daylight, terrain materials, contact maps and cleanup on reroll. Omit `--headless` to read back every mesh join and the contact textures on the GPU. |
| `godot --headless --path . --fixed-fps 60 --script tests/vegetation.gd` | Grass contact and recovery, airborne particle visibility, batch sizes, seed replay and wind materials. Omit `--headless` to check individual placements and wind phases on the GPU. |
| `godot --headless --path . --fixed-fps 60 --script tests/appearance.gd` | Check facial sliders, skin, blinks, expressions, hands, outfit fit and saved appearances |
| `godot --path . --disable-render-loop --audio-driver Dummy --script tests/eyelids.gd` | Check 1,230 closed-eye views including the presets and shopkeepers, confirm both eyes reopen and check 88 hair and height combinations on the Face tab |
| `godot --headless --path . --fixed-fps 60 --script tests/hair_motion.gd` | Check hair, hats, local and remote ponytail lift, damping and teleport recovery |
| `godot --headless --path . --fixed-fps 60 --script tests/motion_layers.gd` | Measure clearance between the long cloak, bare heels and boots at 30, 60 and 120 Hz |
| `godot --headless --path . --script tests/characters.gd` | Four character slots, save protection and selection after restarting Godot |
| `godot --headless --path . --script tests/lobby.gd` | Two players, character switching, masked invites, retries, host-only start, leaving and rejoining |
| `godot --headless --path . --script tests/loading.gd -- 2` | Leave during construction, replace the guest, cancel as host and verify cleanup |
| `godot --headless --path . --script tests/loading.gd -- 3` | Time out a stalled loader and release the two remaining players |
| `godot --headless --path . --script tests/loading.gd -- 4` | Check duplicate names, progress validation, locked controls and stable seats after a departure |
| `godot --headless --path . --script tests/party.gd -- 3` | Three players, distinct armor and simulated cloaks, class dodges, directional attacks and movement locks, separate cameras, movement and a guest leaving mid-game |
| `godot --headless --path . --script tests/party.gd` | Four players, the same gameplay checks, and refusal of a fifth connection |
| `godot --headless --path . --script tests/host_migration.gd -- 2 quit` | Host exits through the menu. The remaining player takes over and finishes combat. |
| `godot --headless --path . --script tests/host_migration.gd -- 4 crash` | Stop only the test’s disposable host process. Check the pause, last movement, equipment, Bleed, Trauma and new hits. |
| `godot --headless --path . --script tests/host_migration.gd -- 4 chain` | Three successive handoffs, including two players with the same name |
| `godot --headless --path . --script tests/host_migration.gd -- 4 late` | Delay the replacement host for three seconds while both other guests connect. Check that all three survivors resume. |
| `godot --headless --path . --script tests/host_migration.gd -- 3 respawn` | Quit between death and respawn. Check that the raider returns and each survivor earns XP once. |
| `godot --headless --path . --script tests/host_migration.gd -- 4 tavern` | Keep chairs, pay for one round, finish the order and drink after changing hosts. |
| `godot --headless --path . --script tests/host_migration.gd -- 4 road` | Crash in Dunmourn. Keep the world seed, town, party and street clock. |
| `godot --headless --path . --script tests/host_migration.gd -- 3 stream` | Lose the host while the successor is in Dunmourn. Check the guests’ seats and shared round on return to Highhaven |
| `godot --headless --path . --script tests/host_migration.gd -- 4 rooftop` | Lose the host while the successor and a guest are hanging. Finish the climb after migration. |
| `godot --headless --path . --script tests/host_migration.gd -- 4 backup` | Simulate a successful backup mapping without contacting a router. Keep a Mage’s open portal. |
| `godot --headless --path . --script tests/host_migration.gd -- 4 partial` | Reject a missing rejoin ticket. Resume the rest of the party and return the disconnected guest to setup. |

To try a mechanic directly as a Warrior, open `levels/test_level.tscn` and press **F6**. Models load at runtime. Use **F5** and select a character to try another class. The reusable controller and camera are in `player/player.tscn`.

Discuss game design on the [idea board (in Swedish)](IDEAS.md), claim work on the [task board](TASKS.md), and see the [contributor guide](AGENTS.md) for repository conventions.

See [menu artwork and font credits](assets/menu/CREDITS.md) and [landscape texture sources](assets/world/CREDITS.md).

## Planned builds

A build script will create the `build/` folder at the repository root and export both a Linux executable and a Windows executable (`.exe`) into it. Each run will rebuild both binaries from the current local source. Git ignores the entire `build/` folder.
