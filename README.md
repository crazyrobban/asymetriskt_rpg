# asymetriskt_rpg

Robert, Paul and Linus are building a 3D medieval co-op RPG in Godot. Each player explores the world from an over-the-shoulder perspective.

## Run the prototype

Open `project.godot` in Godot 4.8 and press **F5**. Choose **North Road** for six connected zones, **Explore Valley** for a single valley, **Solo Test Level** for the sandbox or **Co-op Lobby** to play together. The sandbox is a flat 100 × 100 metre plane with a one-metre grid. Walk off an edge to respawn at your starting point.

| Input | Action |
| --- | --- |
| Mouse or arrow keys and Enter | Navigate the menu |
| W A S D | Move relative to the camera or your locked target |
| Tab | [Lock onto an enemy](#target-lock) or cycle to the next one |
| Middle mouse button | Release target lock and resume free camera movement |
| Shift | Hold to sprint while standing |
| Double-tap A or D | Dodge left or right relative to the camera |
| I | Open or close the inventory |
| E | Use [Trauma Attack](#dagger-trauma) when prompted, otherwise pick up the nearest personal item within two metres |
| C | Toggle [sneaking](docs/screenshots/sneaking.png) for any class |
| Space | [Jump from the ground](docs/screenshots/rogue-jump.png) (Rogue only) |
| Mouse | Orbit the character when unlocked |
| **F** | Draw or sheathe the equipped weapon |
| **Q** | Sweep the legs with a drawn weapon |
| Left mouse button | [Attack](#directional-attacks) with the drawn weapon or punch with empty hands |
| Right mouse button | Hold to [raise both arms](docs/screenshots/unarmed-guard.png) and block incoming damage. A [shield](docs/screenshots/blocking.png) appears below your character while blocking. |
| Esc | Open or close the [game menu](docs/screenshots/escape-menu.png) during play, or go back in menus |

[Compare walking and sneaking](docs/screenshots/player-movement.mp4) for all three classes. Walking rolls from heel to toe, with the opposite arm swinging forward. Press **C** to shift your weight, bend your knees and take shorter steps on the balls of your feet. Both gaits adjust to your height, speed, turns and the slope underfoot.

Sneaking slows you down. The **Sneaking** indicator stays visible until you toggle it off or leave the ground. A Rogue who jumps while sneaking resumes sneaking on landing. Other players see both poses in co-op.

**Esc** releases the mouse and pauses solo play and Combat Practice. Select **Resume** or press **Esc** again to recapture the mouse. **Quit** returns to the main menu. In co-op, the game continues while your menu is open. Quitting as a guest leaves the party. Quitting as the host ends the session for everyone.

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

Each dodge spends 30 of your 100 stamina. The green bar appears when you spend stamina and hides when full. Recovery starts after one second at 20 per second. Below 30, the second tap leaves stamina untouched.

[Watch all four dodges](docs/screenshots/dodges.mp4) · [Compare the poses](docs/screenshots/dodges.jpg)

### Settings

Open [Settings](docs/screenshots/settings.png) on the main menu. Use the arrows or click a value to change it. **Apply** saves preferences to `user://settings.cfg`. **Cancel** or **Esc** discards your changes.

Changing display mode or resolution opens a [10-second preview](docs/screenshots/display-confirmation.png). Choose **Keep** to save. **Revert**, **Esc** or letting the timer expire restores the previous display and leaves other edits pending.

- **Windowed** resizes the window. **Bordered fullscreen** maximizes it with a frame. **Fullscreen** requests exclusive mode and **Borderless fullscreen** uses desktop fullscreen. Some desktops handle both fullscreen modes identically.
- In maximized and fullscreen modes, resolution scales the 3D world while the interface stays sharp at desktop resolution.
- **Shadows** can be disabled. **Low** uses one shadow map over a shorter range. **High** restores four cascades and each scene’s full shadow distance.
- **Gore** defaults to on. Turn it off to hide blood droplets on your screen. Bleed damage and the status timer remain the same for everyone.
- **Grass effect** adds wind-blown grass to Explore Valley. Switch it off to reduce rendering work. Crops, flowers and swaying trees stay visible.
- **Sound effects** controls footsteps and combat sounds. **Music** controls a separate bus for future tracks. Set either to zero to mute it.

Footstep sounds play when each foot lands. Sprint for faster, louder steps or sneak for quieter ones. In **Explore Valley**, walk from grass onto a dirt road and cross a wooden bridge. Wade through the river beside it to hear splashes until you reach dry ground. The test and combat floors sound like stone. In co-op, footsteps come from each player’s position and fade out over 20 metres.

### North Road

Choose **North Road** from the main menu for a solo journey through six connected zones. The route extends 4.8 km from south to north. Each zone spans 500 × 800 metres. Follow the road north past the red banners. The first line of the HUD shows your current zone. Names, order and safety stay fixed while the seed changes road bends, terrain, vegetation and landmark positions.

| Zone | What to look for |
| --- | --- |
| 01 · [Goldfields](docs/screenshots/north-road-goldfields.jpg) | Fenced wheat fields and hay bales |
| 02 · [Alder Downs](docs/screenshots/north-road-barn.jpg) | Red barns, pasture and a wagon beside the road |
| 03 · [Reedford](docs/screenshots/north-road-river.jpg) | Two [campsites](docs/screenshots/north-road-camp.jpg) and a timber bridge over the river |
| 04 · [Highhaven](docs/screenshots/north-road-market.jpg) | A safe village with a windmill, cottages and two market stalls |
| 05 · [Thornwood](docs/screenshots/north-road-thornwood.jpg) | A [timber shelter](docs/screenshots/north-road-shelter.jpg), dense woods, a [river crossing](docs/screenshots/north-road-woodland-bridge.jpg) and a wildflower clearing |
| 06 · [Frostgate Pass](docs/screenshots/north-road-frostgate.jpg) | Flagged cairns mark the [climb](docs/screenshots/north-road-climb.jpg) to two stone towers at the snowy summit |

All six zones stay loaded. Cross the passes in either direction without losing dropped gear. **R** starts a fresh route and returns drops to your travel kit. Your saved inventory stays unchanged. Danger labels describe the intended difficulty. Camps have no enemies yet and the market traders are placeholders.

To replay the pictured route, run the following command. Use `--zone=1` through `--zone=6` to pick an entrance. Start in Thornwood with `--zone=5` or Frostgate Pass with `--zone=6`. Omit `--seed=681` to randomize the layout.

```sh
godot --path . levels/world/north_road/north_road.tscn -- --seed=681 --zone=1
```

To edit the route, change [the zone profiles](levels/world/north_road/biomes.gd). Each zone sets its terrain, trees, fields and five ordered sites. A `river` site creates a channel and bridge. A `market` site adds cottages, a windmill and vendor stalls. Fields and bridges use the same low elevation, so place them on `LOWLAND` or `WOODS` terrain. Set the zone type to `Sanctuary` to mark it safe.

### Explore Valley

Pick a character to start on the southern approach. Follow the road across the first bridge, past the windmill and through the village. Continue over the mountain pass to the second river. You can leave the road to explore the woods, meadows and fields. The mountains mark the boundary and the cottages have no interiors.

[Watch the wind move through the valley](docs/screenshots/wind.mp4) · [See the woodland](docs/screenshots/woodland.png)

Grass grows in patches across the meadows, along paths and around field edges. Each 16-metre tile uses a shared MultiMesh blade cluster. A vertex shader bends the tips as gusts pass. Spruce, fir, oak and birch crowns sway in the same gusts while the trunks stay rooted.

The valley is a solo exploration level. **R** generates a new layout and returns dropped items to your bag. Your travel kit starts with your saved outfit. Equipment changes and drops here are temporary and do not change your saved inventory. **Esc** opens the game menu.

The upper left shows the seed. To revisit the [pictured valley](docs/screenshots/valley.png), run the following command from the project root. Replace `681` with another seed to replay a different layout.

```sh
godot --path . levels/world/valley.tscn -- --seed=681
```

[Watch the village approach](docs/screenshots/valley.mp4) · [See the farms from above](docs/screenshots/valley-farms.png) · [Riverbank reflections](docs/screenshots/riverbank.png) · [View from the bridge](docs/screenshots/river-bridge.png)

### Combat Practice

Choose **Combat Practice** from the main menu to fight a raider with your selected character, or run `levels/block_practice.tscn` with **F6** as a Warrior. Walk toward the raider to draw it out. Hold right mouse through the mace swing to block, step away to dodge, or sprint away to escape. Each unblocked hit costs 10 HP. Press **R** to restart.

Face the enemy, release block and left-click. Wait for the gold bar below your health to refill before attacking again. Misses also use the cooldown.

| Attack | Damage | Rogue cooldown | Warrior and Mage cooldown |
| --- | --- | --- | --- |
| Punch within 1.5 metres | 5 | 0.40 s | 0.65 s |
| Sword attack on blade contact | 10 | 0.70 s | 0.88 s |
| Mace | 12 | 0.96 s | 0.96 s |
| Dagger head strike | 15 | 0.53 s | 0.53 s |
| Dagger Trauma Attack | 5 | 0.53 s | 0.53 s |

#### Knock off the raider's helmet

1. Open **I**, equip **Flanged mace**, and close the inventory. In Combat Practice or co-op, face the armored raider at close range.
2. Press **Q** to sweep its legs, or let a teammate knock it down. Start **W + left-click** while the two-second **PRONE** ring is filling. A connecting mace overhead deals 5 damage and knocks the helmet off once. A standing hit leaves it attached.
3. Equip **Dagger** or have your teammate approach with one. Use **W + left-click** for a close head strike after the raider stands up. While it is still down, **S + left-click** aims low. A dagger hit on the exposed head deals 15 damage. The helmet blocks dagger hits before removal and the breastplate keeps blocking body hits afterward.

The raider stays unhelmeted until defeated. A new raider starts fully armored. The host shares the armor state and damage, while each machine simulates the falling helmet.

#### Dagger Trauma

With the helmet off, face the raider at close range and press **E** when **Trauma Attack** appears. The dagger aims low against a prone raider. You still need to hit the exposed head. The strike deals 5 damage and starts a five-second **TRAUMA** countdown. Each successful application or refresh produces a [pink ring and sparks](docs/screenshots/trauma-impact.png) at the point of impact, with a low thud that follows the SFX volume setting.

During the countdown, **65% of each direct hit** from anyone in the party builds the [pink meter](docs/screenshots/trauma.png). The opening strike adds 3.25. A teammate's 12-damage mace hit brings the total to 11.05. Land another E strike to renew the five seconds. The accumulated amount stays when the timer runs out.

The raider dies when its HP falls **below** the pink meter, even after the countdown ends. At 11.05 Trauma, 12 HP is safe and 11 HP triggers **TRAUMA DEATH!** Bleed can cross that threshold without increasing Trauma. A fresh raider starts at zero.

[Flanged mace](docs/screenshots/mace.png) · [Armored raider](docs/screenshots/great-helm.png) · [Helmet knockoff](docs/screenshots/helmet-off.png) · [Dagger](docs/screenshots/dagger.png) · [Blender sources](tools/weapons/README.md)

#### Weapon stances

Press **I** and equip a weapon to draw it. Press **F** to stow your gear at the hip or on your back while keeping it equipped. You can turn normally, punch and block with empty hands. Press **F** again to draw. Finish an attack or dodge and release block before switching.

[Watch all 12 weapon sets](docs/screenshots/weapon-motion.mp4) in a 36-second comparison. The attacks play in slow motion. Compare the [ready stances](docs/screenshots/weapon-guards.png) and [foot placement from behind](docs/screenshots/weapon-stances.png). A sword leads with a long step, a greataxe uses a wide base, and a pair of daggers sits low. Each fighter shifts weight over planted feet, tightens their grip and braces for contact.

- With a sword, axe or mace and shield, the shield-side foot leads. Hold **right-click** to [raise the guard](docs/screenshots/shield-guard.png).
- The Rogue uses a reverse grip with one or two daggers. Equip **Dagger** followed by **Off-hand dagger**. All classes cross both blades when blocking.
- The greatsword sweeps out to the character’s right at rest. Press **F** to [carry it point down](docs/screenshots/weapon-carry.png).
- A staff uses both hands alone. Equip a sword as well to [move the staff to the left hand](docs/screenshots/weapon-pairs.png). Normal attacks alternate hands for both dual-wield combinations.

#### Greataxe combat lab

Open [Combat Lab](tools/combat_lab/combat_lab.tscn) in Godot 4.8 and press **F6**. The Warrior starts with a looping overhead strike against a stationary raider. [Watch the diagonal chop](docs/screenshots/greataxe-diagonal.mp4) or inspect the [low backswing](docs/screenshots/greataxe-backswing.png).

- With **Offset swing** enabled, press **1** for Compact, **2** for Extended or **3** for Rotational (default). All three share the same backswing. In Rotational, the axe rises over the right shoulder. The hips and shoulders turn before contact, driving one diagonal cut down to the outside of the left leg. Switch during playback to restart, or pause with **Space** and switch at the same frame. Set the distance to **2.8 m** to see the full swing without hitstop. [Compare frames 62, 65, 68 and 76](docs/screenshots/greataxe-diagonal.png).
- **Offset swing** previews a lab-only chop that sweeps low past the right hip before rising beside the shoulder. **Slow pull** adds 0–400 ms at the low point. The 400 ms windup slows the backswing. The hips turn first, then the chest and hands pull while the axe head keeps drifting back. The default 200 ms pull extends the 1,600 ms swing to 1,800 ms. Set it to zero to compare both clips at equal timings. Gameplay still takes 1,200 ms. [Watch the diagonal chop and follow-through](docs/screenshots/greataxe-follow-through.mp4). To inspect the low-left finish, set **Target range** to 2.8 and pause near frame 80.

- Press **A / D / W / S** to play left, right, overhead or stab. **Space** pauses or resumes, **R** restarts and **Right arrow** advances one animation frame at 60 Hz, skipping any remaining hitstop. Right-drag to orbit and scroll to zoom.
- Drag a phase slider to restart with the new duration. The timeline marks the six phase boundaries. The frame and contact clocks exclude hitstop. Try **0.25×** speed and compare the default **1.5 m** range with **2.8 m** for a miss. The trail follows the axe tip and turns gold on contact. The actual damage check sweeps the head and both edges.
- **Save** stores the slow pull duration and all four timing profiles in `user://greataxe_lab.cfg`. **Load** replaces the four preview profiles. **Reset** restores the selected attack. Swing style, staging, playback, camera kick, hitstop and stagger are temporary preview controls. They never affect a co-op session.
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

Equip a sword, dagger or greatsword and close the inventory to hear its draw. Press **F** to stow it silently and **F** again to hear the matching draw. Dual daggers play one cue when drawn together. Nearby players hear these [combat sounds](assets/audio/combat) in 3D. Adjust **Sound effects** in Settings.

Press **Q** in sword range to sweep a raider or imp off its feet. The sweep interrupts the enemy without dealing damage. A gold ring fills clockwise over **two seconds** above the fallen enemy. While **PRONE** is visible, start **W + left-click** to land a **20 HP** critical overhead. You or a teammate can finish the combo. The blade must connect, but it can land after the ring fills. Only the first successful critical uses the opening. Another sweep cannot extend it.

To inflict **Bleed**, land **S + left-click** while the enemy is still prone. The sword angles down for the stab. It deals the usual 10 damage, then 2 damage every second for six seconds, even after the enemy stands up. Red droplets and a countdown show the remaining duration. A second prone stab restarts the six seconds without stacking damage. The overhead opportunity stays open until used or expired.

[Prone stab](docs/screenshots/prone-stab.png) · [Bleed after recovery](docs/screenshots/bleeding.png) · [Prone timer](docs/screenshots/prone.png) · [Critical hit](docs/screenshots/critical.png)

In co-op, walk eight metres straight ahead from spawn to find a stationary practice raider. The [raider’s health bar](docs/screenshots/party-health.png) appears in the upper right for everyone, even before the first hit. It hides on defeat and returns at full health when the raider respawns three seconds later. The host resolves reported hits for the whole party. Teammates take no damage. Use Combat Practice solo to fight moving opponents.

[All four attacks at half speed](docs/screenshots/directional.mp4) · [Fight an imp](docs/screenshots/slash.mp4) · [Sword windup](docs/screenshots/slash.png) · [Edit the sword in Blender](tools/weapons/README.md)

A Demon Imp spawns near you every 30 seconds of active play, even if the raider is defeated or another imp is still alive. The upper right shows the nearest enemy’s health and the countdown. Each imp has 40 HP and deals 5 damage per unblocked hit. A punch makes the imp flinch, but its hatchet swing continues. Block as the hatchet comes down or step out of reach, then counter with a punch or a weapon strike.

A killing punch knocks the imp backwards. A finishing slash sends it in the direction the blade was moving. The imp drops its hatchet in either case. The body and weapon stay where they land until you reset or leave Combat Practice. The hatchet is scenery and cannot be picked up.

[Imp encounter](docs/screenshots/imp-combat.mp4) · [Fallen imp and hatchet](docs/screenshots/imp-defeat.png) · [Blender source and export instructions](tools/imp/README.md) · [Practice preview](docs/screenshots/raider.png) · [Warrior punch](docs/screenshots/punch.png)

### Create or select a character

Open **Characters** on the main menu. Solo and co-op also open the picker when you have no active character.

1. Choose one of four empty slots. Enter a name of 1–16 characters and select **Warrior**, **Rogue**, or **Mage**.
2. Select **Review character**. Use **Body** for gender, height (160–205 cm), body fat, fitness and skin tone. **Breast size** appears only after you select **Female**. Drag the preview to turn it and scroll over it to zoom.
3. Choose **Face presets** to try a face and hairstyle without changing your build or skin tone. **Veteran** has a shaved head, freckles, a nose scar and a blond goatee on male characters. **Restore original face** returns to the face you started editing.
4. Adjust proportions on **Face** and **Eyes**. Use **Details** for lips, freckles, cheek warmth and scars. **Hair** offers six styles, seven colors and optional facial hair for male characters.
5. Choose **Edit character** to go back or **Create character** to save. Name and class are permanent. To change appearance later, open **Characters** and click **Customize** beneath a filled slot. Click the slot itself to play.

All three classes share one [player rig](tools/avatar/README.md). Warriors start broad and tall (190 cm), Rogues in between (180 cm), and Mages lean (175 cm). Fitness and body fat affect muscle definition. Underwear is red for Warriors, green for Rogues and purple for Mages. Female characters wear a matching bra. Clothes fit the selected build. Appearance leaves stats, reach and collision unchanged.

For the [full-body Veteran](docs/screenshots/veteran-body.png), start with a male Warrior, choose **Face presets → Veteran**, then set [Body](docs/screenshots/veteran-editor.png) to **190 cm**, **15% body fat** and **88% fitness**.

Godot stores each slot locally under `user://characters/`. Older saves keep your choices and default the new size setting to 40%. Joining a co-op session shares your selected appearance with the party.

[Character slots](docs/screenshots/characters.png) · [Appearance editor](docs/screenshots/appearance.png) · [Facial details](docs/screenshots/facial-details.png) · [Veteran portrait](docs/screenshots/character-portrait.png) · [Watch the models turn](docs/screenshots/character-motion.mp4) · [Class defaults](docs/screenshots/classes-front.png) · [Female examples](docs/screenshots/classes-female.png) · [Back view](docs/screenshots/classes-back.png)

### Equip weapons and clothing

Press **I** to open the inventory. Equipment slots sit to the left of a 10 × 10 backpack. Drag the character preview on the right to rotate it.
The [starter kit](docs/screenshots/starter-kit.png) includes six pieces of brown clothing, a sword, mace, axe, two daggers, a greatsword, greataxe, staff and shield. Leave space for both items when switching from a pair to a two-handed weapon.

- Hover over an icon or focus it with the keyboard to see its [stats](docs/screenshots/item-stats.png). Each weapon shows base damage and the current class’s cooldown. Starter clothing is cosmetic.
- Click an item or press **Enter** to equip or remove it. You can also drag it to its matching slot or a free spot in the backpack. The hat, gloves and shoes take 2 × 2 cells. The shirt, pants, cape, shield and weapons take 2 × 3 cells.
- Right-click an item, press **Delete** while focused or drag it to **Drop** to leave a labeled pouch. The inventory shows each drop’s direction and distance. Close with **I** or **Esc**, walk within two metres and press **E** to collect it.

Backpack positions, equipment and drop locations persist per character in `inventory.json`. Older saves automatically pack the items in your bag. Direct F6 sessions use a temporary kit. The inventory pauses solo play. In co-op the game keeps running and everyone sees your outfit. Only you see and collect your drops.

Equip the brown cape, sprint, turn sharply and stop. The cloak stays pinned at the shoulders, swings through turns and settles behind you. Press **F** to stow a greatsword or greataxe. The [back mount](docs/screenshots/cloak-clearance.png) tilts with the cloth as you run or crouch. Each co-op client simulates the fabric locally. It has no effect on movement or combat. [Watch the clip](docs/screenshots/cloak.mp4) · [Running screenshot](docs/screenshots/cloak.png)

[Arming sword](docs/screenshots/sword.png) · [Inventory](docs/screenshots/inventory.png) · [Clothing fit](docs/screenshots/clothing-fit.png) · [Picking up a drop](docs/screenshots/pickup.png)

### Preview the loot chest

Open `levels/loot_chest_preview.tscn` and press **F6**. The chest sits beside the player. Press **L** to open or close it, including halfway through a swing. Walk around it to check the hinges, golden glow and rising pixie dust.

[Watch the preview](docs/screenshots/loot-chest.mp4) · [Inspect the open chest](docs/screenshots/loot-chest.png) · [Blender source](tools/loot/loot_chest.blend)

Instance `loot/loot_chest.tscn` with its origin on the ground. Call `set_open(true)` to lift the lid or `set_open(false)` to lower it. The coins and gems are decorative. RPG-65 covers loot interaction and multiplayer access.

### Play together (2–4 players)

1. All players open **Co-op Lobby** on the same game version. Choose a character if prompted.
2. The host chooses **Host** and selects **Create lobby**. Leave **Automatic port forwarding (UPnP)** enabled for internet play.
3. Wait for the **Internet** address, then select **Copy invite**. Send the same invite privately to up to three guests. For the same network choose **Local**, or choose **This PC** for multiple instances on one computer.
4. Each guest selects **Join**, pastes the full invite, and selects **Join lobby**.
5. Once everyone appears in the roster, the host selects **Start test level**. You can start with one, two, or three guests. Each player controls one character and camera.

New players can join only in the lobby. If a guest leaves during play, the others keep playing. If the last guest leaves, the host returns to the waiting lobby. Closing the host session disconnects all guests.

The host controls admission and scene changes. Each client reports its own character movement. Invites contain the host's IPv4 address, UDP port and session code. Use this prototype with trusted friends. The connection is unencrypted.

The host requests one [UPnP mapping](https://docs.godotengine.org/en/stable/classes/class_upnp.html) and removes it on normal exit. The requested lease is 24 hours, with a permanent mapping fallback for routers that require it. After a crash, check the router for a leftover rule. If the router cannot map the port, local invites still work. Firewalls and upstream NAT can prevent internet connections even if mapping succeeds. There is no relay.

[Lobby preview](docs/screenshots/lobby.png) · [Four-player preview](docs/screenshots/coop.png)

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
| `godot --headless --path . --script tests/settings.gd` | Apply, cancel, display confirmation and rollback, shadows, volume and persistence across restarts |
| `godot --headless --path . --fixed-fps 60 --script tests/north_road.gd` | Check 64 seeds and three generated layouts, compare every terrain seam, then traverse all six zones and both bridges in both directions while tracking camps, vendors and dropped gear |
| `godot --headless --path . --fixed-fps 60 --script tests/world.gd` | Generate three valleys, replay seeds, check reflections and obstacles, then verify footsteps on grass, dirt, bridge decks and in rivers |
| `godot --headless --path . --fixed-fps 60 --script tests/escape_menu.gd` | Fades, pausing, input isolation, Resume and Quit. Omit `--headless` to check mouse capture. |
| `godot --headless --path . --fixed-fps 240 --script tests/crowd.gd` | Lethal strike in a group, single-hit swings, health bar fallback and retargeting between physics ticks |
| `godot --headless --path . --fixed-fps 60 --script tests/target_lock.gd` | Acquisition, switching, camera, orbit radius, approach, retreat, dodge, directional hits and release |
| `godot --headless --path . --fixed-fps 60 --script tests/dodge.gd` | Double taps, stamina, class poses, saved Mage perk, collision and evasion |
| `godot --headless --path . --fixed-fps 60 --script tests/movement.gd` | Rogue jumps, C toggle, sneak poses, speed and detection range for each class |
| `godot --headless --path . --fixed-fps 60 --script tests/locomotion.gd` | Foot sliding, toe roll, gait timing, arm swing, planted turns, slopes, stops and quick restarts across three builds |
| `godot --headless --path . --script tests/footsteps.gd` | Real-time footstep cadence, SFX mute, silence at rest and in the air, and nearby versus distant co-op audio |
| `godot --headless --path . --script tests/combat_audio.gd` | Real-time mixer checks for blade draws, SFX mute, armor, exposed heads, misses, imp hits, killing blows, cancellation and Trauma |
| `godot --headless --path . --fixed-fps 60 --script tests/attacking.gd` | Punches, misses, cooldowns, guard transitions and raider defeat |
| `godot --headless --path . --fixed-fps 60 --script tests/trauma.gd` | Dagger head contact, five-second timer, refresh, pink meter, exact threshold and Bleed deaths |
| `godot --headless --path . --fixed-fps 60 --script tests/helmet.gd` | Mace knockoff, armored body, exposed head and weapon reach across class and height settings |
| `godot --headless --path . --fixed-fps 60 --script tests/bleeding.gd` | Prone stabs, six damage ticks, particles, refresh, lethal hits and standing stabs |
| `godot --headless --path . --fixed-fps 60 --script tests/reaction.gd` | Sweep, two-second window, late contact, missed follow-up, recovery and lethal critical |
| `godot --headless --path . --script tests/party.gd -- 2` | Independent targeting, shared critical, Bleed, respawn, guest helmet removal, host dagger strike, shared health bar, Trauma effects, growth, expiry, death and reset |
| `godot --headless --path . --fixed-fps 60 --script tests/arsenal.gd` | Check planted feet, arm continuity, grips, breathing, parries, crouch transitions and recovery with 12 weapon sets on all classes and both body types at both height limits |
| `godot --headless --path . --fixed-fps 60 --script tests/combat_lab.gd` | Greataxe timings, local presets, hit and miss feedback, slow motion and frame stepping |
| `godot --headless --path . --fixed-fps 60 --script tests/weapon_contact.gd` | Check movement lock, contact and single-hit damage for 56 directional attacks, including both hands of each paired set |
| `godot --headless --path . --fixed-fps 60 --script tests/weapon_stances.gd` | Draw and sheathe the sword, mace and dagger, check idle poses and recovery, then punch with the weapon stowed |
| `godot --headless --path . --fixed-fps 60 --script tests/sword.gd` | Four sword paths, movement and direction locks, free hand clearance, damage, misses, switching weapons and knockback |
| `godot --headless --path . --fixed-fps 60 --script tests/demon_imp.gd` | Timed spawns, pausing, imp animations, hatchet contact, blocking and defeat |
| `godot --headless --path . --fixed-fps 60 --script tests/imp_ragdoll.gd` | Killing punches, simulated sideways swings, hatchet release, pausing and frozen remains |
| `godot --headless --path . --fixed-fps 60 --script tests/raider.gd` | Raider detection, chase, damage, blocking, dodging and escape |
| `godot --headless --path . --fixed-fps 60 --script tests/cloak.gd` | Shoulder attachment, leg and weapon clearance, swing and settling across classes and body sizes |
| `godot --headless --path . --fixed-fps 60 --script tests/loot_chest.gd` | Chest scale, floor contact, visibility, glow, rising dust and reversible lid motion |
| `godot --headless --path . --fixed-fps 60 --script tests/inventory_grid.gd` | Item icons, stats, grid placement, drag and drop, invalid moves and legacy saves |
| `godot --headless --path . --fixed-fps 60 --script tests/inventory.gd` | Clothing fit, equipping, pickup range, duplicates, failed saves and slot isolation |
| `godot --headless --path . --fixed-fps 60 --script tests/vegetation.gd` | Grass toggle, batch sizes, seed replay and wind materials. Omit `--headless` to check individual placements and wind phases on the GPU. |
| `godot --headless --path . --fixed-fps 60 --script tests/appearance.gd` | Check facial sliders, skin, blinks, expressions, hands, outfit fit and saved appearances |
| `godot --headless --path . --script tests/characters.gd` | Four character slots, save protection and selection after restarting Godot |
| `godot --headless --path . --script tests/lobby.gd` | Two players, invalid invites, host-only start, leaving and rejoining |
| `godot --headless --path . --script tests/party.gd -- 3` | Three players, replicated outfits, class dodges, directional attacks and movement locks, separate cameras, movement and a guest leaving mid-game |
| `godot --headless --path . --script tests/party.gd` | Four players, the same gameplay checks, and refusal of a fifth connection |

To try a mechanic directly as a Warrior, open `levels/test_level.tscn` and press **F6**. Models load at runtime. Use **F5** and select a character to try another class. The reusable controller and camera are in `player/player.tscn`.

Discuss game design on the [idea board (in Swedish)](IDEAS.md), claim work on the [task board](TASKS.md), and see the [contributor guide](AGENTS.md) for repository conventions.

See [menu artwork and font credits](assets/menu/CREDITS.md).

## Planned builds

A build script will create the `build/` folder at the repository root and export both a Linux executable and a Windows executable (`.exe`) into it. Each run will rebuild both binaries from the current local source. Git ignores the entire `build/` folder.
