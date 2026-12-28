# Great axe combat lab

Use the [great axe review sheet](greataxe_review.md) for a five-minute playtest, a checklist for each development pass and a feedback template.

Use **Playtest** to feel when control returns after a strike. Use **Playback** to scrub the animation and compare the timing bands. Recovery settings apply to both modes and only affect the lab.

## Start here

1. Open [combat_lab.tscn](combat_lab.tscn) in Godot 4.8 and press **F6**. From the project root you can also run `godot --path . tools/combat_lab/combat_lab.tscn`.
2. Press **F2** to switch modes. In Playtest, **Esc** pauses and frees the mouse. Click **Recovery** above the tuning panel on the right.
3. Enable **Input guide**. Start at **0.50×** combat speed. Click the arena to resume. Press **R** between attempts to restore the starting distance and clear any queued input.

![Overhead recovery with the buffer open, the movement band about to start, and the recovery controls on the right](../../docs/screenshots/greataxe-recovery.png)

## Playtest controls

| Input | Action |
| --- | --- |
| Left-click | Light cut |
| F | Heavy, or the next attack in a mint chain window |
| A or D with left-click or F | Open from the left or right |
| W or S with left-click | Grounded overhead or shaft bash |
| Q | Underhand |
| Direction + right-click | Parry |
| Right-click again | Kick after a successful parry |
| Direction + Space | Dodge |

Wait for the parry to connect, then **right-click again** during the counter window to kick. You can keep holding the movement key or release it. Holding the mouse button through contact, releasing it or clicking early never queues a kick. **E** is unbound in Playtest. **F** stays heavy with W or S held.

![Follow-up prompt after a successful parry](../../docs/screenshots/greataxe-kick-keys.png)

## Fight the active knight

Press **F3 → Opponent → Start sparring**. You can also choose **Active sparring** under **Tuning → Opponent** in Playtest. **Esc** pauses for tuning. **R** starts a fresh round. **C** toggles the input guide. **F2** switches back to Playback. The stationary dummy, retreating target and scripted parry drill remain available. Use **Opponent → Knight** for a repeated axe or greatsword attack.

![The active great axe knight with two health bars and the incoming parry direction](../../docs/screenshots/greataxe-sparring.png)

Both fighters can deal damage in one exchange. A basic hit leaves the other fighter's swing, queued follow-up and recovery intact. Hitstop holds the attacker briefly. A successful parry slows the attacker and breaks their chain. You can still counter after your own parry. A dodge protects either fighter during its evasion frames.

| F3 section | What to try |
| --- | --- |
| Actions | Tune individual parry, dodge, attack, follow-up and recovery windows. |
| Combat rules | Compare cancellation rules and input buffering. In **Health & damage**, adjust starting HP and each fighter's damage. **Rounds** controls unlimited health, auto reset, hitstop and parry stagger. |
| Opponent | Adjust preferred distance, movement speed, retreats, reaction time, aggression and pauses. Use **Attack mix** to isolate a move, side or follow-up. |

![Active knight attack weights and resulting probabilities](../../docs/screenshots/greataxe-attack-mix.png)

**Try a repeatable cancellation test.** Disable knight defence for this exercise. Set light and overhead weights to zero, follow-up to 0%, cuts from your right to 100%, and aggression to 100%. Start at half speed and 2 m. Begin your own heavy, then try **A + right-click** during windup. Repeat with **R** and compare Balanced and Committed. Keep the same seed. Movement and contact can still change the sequence. To practise the other side, set cuts from your right to 0% and use **D + right-click**. **W + right-click** covers overheads and **S + right-click** covers the rising cut. The sparring cue shows the direction during the attack. Use the scripted drill for precise timing prompts.

**Round defaults.** Each fighter starts with 150 HP. Light, heavy, underhand and overhead hits deal 12, 28, 22 and 32 damage respectively. Bash deals 6 and kick deals 8. At zero HP the round ends and resets after two combat seconds. Unlimited health shows cumulative damage taken. Starting HP and seed apply on reset. Use **Save** for a local slot or **Export JSON** to share the whole setup, including the knight. Older profiles use the new sparring defaults.

Both fighters use standard body size. Attack range follows the axe head. At 2 m, two simultaneous overhead steps can carry both blades past their targets. Compare 2.4 m to see the same exchange connect.

### Test knight defence

Open **F3 → Opponent → Knight defence**. The **Responses** tab lets you switch defence off for the original attack-only behaviour. Parry preference sets the split between parry and dodge attempts. **Cancel if permitted** applies only if the knight is busy and the shared combat rules allow a change. A committed swing stays committed.

![Knight defence and response settings](../../docs/screenshots/greataxe-knight-defence.png)

In **Perception**, set reaction time, recognition chance, direction accuracy and timing variation. The defaults are 250–400 ms, 85% recognition, 85% direction accuracy and up to 85 ms of timing error. The knight estimates contact from the visible axe head and shaft in front of it, within 3.25 m. It can miss a cue, guess the wrong side, react late or fall for a feint. Faster attacks may land before the knight has time to raise its guard. The estimates are based on the original great axe timings at 2 m. Changing the speed slider slows both fighters and the reaction clock together.

Enable **Show knight decisions in the arena** to see a read, its countdown and the response under the knight's health bar. The parry direction describes the knight's own movement. A dodge normally goes backwards against side cuts and sideways against high or low attacks. Bash and kick have no dedicated defensive cue. A bash can still punish an early parry.

**Try this comparison**

1. Set **Knight behaviour → Tempo → Aggression** to 0%. The knight can still defend. In **Knight defence**, choose 100% parry preference, recognition and direction accuracy. Set timing variation to 0 ms.
2. Start sparring at 2 m. Press **F** for a heavy. Watch for the parry, then press **R** and repeat. Once the deep draw starts, try cancelling the heavy into a sideways dodge. The knight should commit to the original read.
3. Set parry preference to 0% and compare a heavy with **W + left-click**. Check the direction of the dodge. Restore aggression to test trades. **Reset this tab** restores only the displayed options.

**Save** and **Export JSON** include defensive behaviour and the decision guide. Profiles saved before knight defence keep it disabled until you enable it.

## Compare cancellation presets

In Playtest press **Esc** to pause, then **Cancels** beside **Tuning** and **Recovery**. Select a combat rule preset, click the arena to resume and press **R** for a fresh attempt. In Playback select an attack, then open **Cancels** to scrub its windows. For a useful first comparison, try **F → early left-click → direction + Space** with Committed, Balanced and Free combat.

![Balanced cancellation settings and eligibility bands](../../docs/screenshots/greataxe-cancel-inspector.png)

| Rule preset | Parry / dodge windup | What changes |
| --- | --- | --- |
| Committed | Off | No cancellations. Normal attack chains, buffered inputs and ordinary dodges still work. |
| Deliberate | 0% / 0% | One replacement during preparation. The handoff stays locked. |
| **Balanced** | **40% / 25%** | The previous default. One replacement, a dodge during grip change and no recovery cancels. |
| Responsive | 65% / 50% | Shorter blends and cooldowns. An eligible input interrupts recovery after 65% has elapsed. |
| Free combat | 100% / 100% | Up to five replacements, including heavies. Full windup, immediate eligible recovery cancels and no dodge cooldown or added parry delay. |

These presets change only cancellation rules. They preserve the attack timings, combo windows, weapon animations, starting grip, distance and speed. Use the refined moveset for these experiments. **Previous moveset** keeps cancellations disabled. Edits show as **Custom**. Use **Save** in slot A, B or C before selecting another combat preset. **F3 → Export JSON** includes the whole setup, including custom attack pairs.

- **Rules** controls the master switch, individual replacement actions, grip-change dodges, recovery cancels and multiple replacements. Switching off **Another attack** still allows enabled defences.
- **Windows** lets you select a starting attack and replacement. The preparation and windup sliders each open at the start of their phase. Set either to zero to close that phase. **Transition blend** controls how long the old pose fades into the new one. It ends by the new move's contact or commitment point. Dodge travel starts immediately.
- **Timers** sets the normal dodge cooldown, the extra cooldown for a cancel dodge, maximum parry delay, recovery threshold and repeat cap. The actual extra parry delay scales with windup progress. Recovery and repeat settings take effect when their switches are enabled.
- **F3 → Combat rules → Cancellations → Transitions** shows all replacement options for one attack together. Mint values are enabled. A checked row still needs its global switch. **Reset this tab** restores the selected attack's local settings.

![Per-attack cancellation matrix](../../docs/screenshots/greataxe-cancel-matrix.png)

While **Cancels** is visible, the timeline replaces the chain track with coloured eligibility bands for the displayed action. Return to Tuning or Recovery for the usual chain and buffer bands. Follow the in-fight guide for the current direction, grip and cooldown. A combo takes priority over a competing heavy replacement. The attack cannot switch hands mid-cancel. Only an enabled dodge can interrupt a handoff. Recovery cancels wait for a contacting bash to land its retreat. Parry, dodge, kick and the committed strike itself cannot be repeatedly cancelled. The lab has no stamina costs.

## Try the refined moveset

Press **F3 → Combat rules → Cancellations → Rules**. Choose **Previous moveset** to compare the original motion and input rules with the same timing sliders. Choose **Refined moveset** to restore the new package. Press **Esc**, then **R** in Playtest for a fresh attempt. Profiles from before cancellations open with the previous moveset. Later profiles keep their saved windup values. Switching versions keeps your timings.

![Great axe cancellation settings](../../docs/screenshots/greataxe-cancellation-rules.png)

Select **Balanced** for the following checks. Start at half speed with the stationary target 2 m away. Return to normal speed to judge responsiveness. The input guide uses combat time, so reducing the speed also gives you longer to react.

| Try this in Playtest | What to watch |
| --- | --- |
| Press **F**, then immediately left-click during **CANCEL** | The heavy draw becomes a light in the current grip. Try dodging during that light. The replacement stays committed. |
| During preparation press **direction + right-click**, **S + left-click** or **direction + Space** | Parry, bash or dodge replaces the opener. The first strike never lands. The checkboxes enable each choice individually. |
| Start right, press **A + F**, then **Space** while still holding A | The fighter dodges left, finishes changing hands and lands in left guard. Repeat from left guard with D. |
| Land a light, then respond in the mint window | Left-click repeats the light after recoil. F leads to the heavy. At 3.5 m, miss instead and use **Q** or **F** for the rising cut. |
| After a successful parry, try a fresh right-click, left-click or **F** | Compare a kick, light or heavy against the same stagger. **Parry → Follow-up** controls their shared window. |

### Defensive cancels in windup

Open **F3 → Combat rules → Cancellations → Windup** and pick an attack, or open **Windup** on that attack's page. Set parry and dodge independently from 0% (preparation only) to 100% (all of windup). The settings apply immediately when you resume and are included in presets and JSON. **Reset this tab** resets the selected attack.

![Heavy diagonal windup controls](../../docs/screenshots/greataxe-windup.png)

Press **F** from idle at **0.5×**. During preparation, you can still switch to a same-grip light or shaft bash. As windup begins, try **direction + Space** during the first **25%** or **direction + right-click** during the first **40%**. The guide changes from **Parry / Dodge** to **Parry only**. On the default heavy from the same grip, try frame 16 for both, frame 21 for parry and frame 22 for neither.

The percentage follows the animation phase. The heavy's slow pull can slow the clock. Underhand uses hip drive after the low draw and first step. Bash uses the short drive up to foot plant and locks immediately on contact. A late parry takes an extra 25 ms per 10% of windup, rounded to the nearest combat tick. At 40% that adds 6 ticks (100 ms) to both the motion and the time before the shaft can intercept. The active duration stays unchanged.

You can replace an opener once. A replacement can still earn a regular follow-up. Linked attacks stay committed. A dodge remains the only way out during a handoff, including the middle of an unchained recovery switch. Switching hands uses some of the attack clock. Once the second hand closes, any remaining defensive window is available.

**Cancellations → Timers** sets the delay after landing in 60 Hz ticks. The default is 21 ticks (350 ms), plus 9 ticks for a cancel (500 ms total). Other actions are available on landing. Set both to zero to test without a delay. Use **Save** or **Export JSON** to retain the selected version, rules and cooldowns.

## Configuration and sharing

Press **F3** during Playback or Playtest. Configuration pauses the session. Pick an action and change the sliders. The timing bars update as you drag. Press **Esc** or **F3** to return. Paused Playback recalculates the current frame. During a fight, new attack and defence timings take effect on the next action. The movement and input buffer controls can update the current recovery. Nothing here changes the main game.

![Parry timing, practice drill and profile controls](../../docs/screenshots/greataxe-configuration.png)

### Try a longer parry window

1. Select **Parry → Timing**. Change **Active parry window** from 12 to 18 frames (200 to 300 ms). Gold marks preparation, mint marks the active window and blue marks recovery.
2. Click **Start drill**. This starts a fresh Playtest at the practice distance with the current opponent. Hold the indicated direction and right-click. After a catch, right-click again to kick. Press **R** to restart.
3. Press **F3**. Under **Follow-up**, adjust the kick window and opponent stagger. Under **Recovery**, compare successful and failed recovery. Shortening successful recovery can shorten the kick window. Press **Esc** to continue.
4. Choose **Dodge** to change push-off, evasion, distance and landing time. Try **direction + Space**. **Preview** automatically times the defence against the incoming blow. **Start drill** leaves timing to you.

### Tune attacks

- **Light cut → Follow-up** has separate reaction windows for hits and misses. Select **Queue early** to use an opening and closing percentage instead.
- **Heavy diagonal → Follow-up** controls the window for an underhand. **Underhand → Follow-up** controls the overhead, which requires a hit. The rising follow-up after a missed light uses the underhand settings. **Preview follow-up** automatically queues the move.
- **Recovery** controls how long it takes to return to guard and when movement can start. Movement counts back from the end. Grip changes have separate durations and Playtest switches. For kick and bash, planted steps determine the total duration, so only movement timing is adjustable.
- **Combat rules → Input buffer** queues one new action near the end of attack recovery. Sliders show requested milliseconds or whole frames. Combat runs at 60 ticks per second, so the timing bars show the effective rounded intervals.

### Save a test profile

**Save** (or **Ctrl+S** in Configuration) writes to the selected local slot A, B or C. **Load** restores a slot and restarts the drill. **Reset this tab** restores only the displayed controls. **Reset tuning** restores the whole lab. Save any changes you want to keep first.

Use **Export JSON** to give the current settings a filename, for example `Paul - longer parry.json`. Share that file along with the lab version and a short note about the fight. It contains combat timings, follow-up windows, Playtest grip switches, opponent settings and speed. It excludes the current fight, camera, playback comparisons and input history.

**Import JSON** opens a shared profile and restarts the drill. Save to a spare slot to keep it locally. An invalid profile leaves your settings unchanged.

## Directional attacks in Playtest

1. Start with **Start right** in the top bar. Hold **A** and left-click. The fighter switches to the left grip during the light draw. Release A as soon as you click. After recovery, click again without moving to attack from the left immediately.
2. Hold **D** and press **F** to switch back with a heavy. During the mint follow-up window, hold **A** and press **F**. The underhand keeps the right grip. Press **F** again for the grounded overhead if the underhand hits.
3. Skip a combo and wait for the blue **BUFFER** cue. Press **A + F** and release A. **NEXT** should show **Left heavy**. The fighter changes grip when recovery ends.

The strip below the fighters shows your current **GRIP**, the selected attack and the attack **STATE**. **Can turn** means facing can still adjust. The **CANCEL** cue shows which replacements are legal. Turning can remain available after the cancellation window closes. **C** toggles the strip and the timing guide.

Strafing in idle keeps your grip. In the refined version, holding A or D when recovery starts selects the return grip, unless a combo takes priority. Disable **A / D selects recovery grip** in **F3 → Combat rules → Cancellations** if you prefer to strafe without changing hands. The per-attack switches force an opposite return even without a direction. **W** and **S** take priority over A and D for overhead and bash. **R** restores the starting grip. To tune the two transfers, switch to **Playback** with **F2** and choose either grip change preview. Changes apply to the next Playtest opener. The step shortens when the opponent is very close.

![Switching from right grip into a left heavy in Playtest](../../docs/screenshots/greataxe-directional-play.png)

## Compare the two grips

1. In **Playback**, choose **Combat idle**. Turn on **Target → Solo stance view** for a close view of the fighter. Drag in the arena to orbit and use the wheel to zoom.
2. Pause with **Space** and switch between [**Right grip**](../../docs/screenshots/greataxe-idle-right.png) and [**Left grip**](../../docs/screenshots/greataxe-idle-left.png) in the top bar. The pose stays on the same frame. The hand nearer the blade and the leading foot should swap sides together.
3. Press **F2**. Walk, attack and let the fighter recover. Try the heavy → underhand → overhead combo. The grip stays the same through the backhand and the combo return to guard. Press **R** to restart with the selected starting grip.
4. To change the test stance in Playtest, press **Esc** and use the same selector. This restarts the drill. **Save** and **Load** preserve the stance with the other settings. **Reset tuning** restores the right grip.

The selector stages a grip instantly. Left grip reflects the existing rig and clips. Movement and parry inputs stay relative to your view. The separate handoff animation remains available in the [studies view](../../README.md#earlier-animation-comparisons).

## Grounded overhead into the opposite grip

Select **Overhead** or **Overhead → Grip change** in Playback. Pause and toggle **Previous overhead** in **Timing** to compare poses at the same frame. With the default timing and a stationary target at 2 m, check frame 24 for the high windup and frame 37 for the arm extension. Playtest and the underhand combo always use the new chop. At close range the fighter grips farther up the shaft and cuts more steeply.

![Extended arms at overhead contact](../../docs/screenshots/greataxe-overhead-chop.png)

After the chop, the fighter shifts weight onto the rear heel and draws the axe in low with both hands. **Overhead** returns to the starting guard. **Overhead → Grip change** adds a step through and a low hand exchange into the opposite guard.

Pause at frame **62** with default timing. Leave **Previous overhead** off and toggle **Previous recovery** to compare the rear foot, hips and elbow bend while keeping the same strike. Both comparisons are Playback only.

![Both hands drawing the axe back before the grip change](../../docs/screenshots/greataxe-overhead-pull.png)

- Compare **2 m** with **3.5 m** against the stationary target. A hit and a miss use the same **Overhead recovery**, initially **850 ms**. The duration is saved with the preset. The existing hitstop still applies on contact.
- Enable **Overhead switch in Playtest** and press **F2**. Hold **W** and left-click. Release W and click during the blue buffer to start a new attack from the opposite side once the hands have switched.
- For the combo, press **Q**, then press **F** in the mint window. If the underhand connects, the grounded overhead ends with the same switch. The jumping preview is unchanged. The switch is off on a normal launch.

![The low exchange after the grounded overhead](../../docs/screenshots/greataxe-overhead-transfer.png)

## Missed light into the opposite grip

Choose **Light miss → Grip change** in Playback. The stationary target starts at **3.5 m**. The axe travels across and down while the fighter keeps a wide grip. Watch the hands pass at the bottom of the arc, then catch the shaft low as the feet exchange the lead. **Miss recovery** defaults to **700 ms** after the follow-up window. The preset stores this duration.

- Enable **Miss switch in Playtest**, press **F2**, then left-click once. On a miss, let the mint window expire to change grip. During the blue buffer, left-click without a direction to start the next cut on the new side.
- Press **F** or **Q** during the mint window to take the existing underhand from the original grip. **Chain** controls the reaction window separately from the recovery slider.
- Enable **Hit switch in Playtest** separately to try both outcomes. For the original miss recovery, turn off **Miss switch in Playtest** or compare **Light cut** in Playback at the same distance. Both switches start off on a normal launch.

![The low catch during a missed light](../../docs/screenshots/greataxe-miss-transfer.png)

## Light hit into the opposite grip

Choose **Light hit → Grip change** in Playback. At **2 m** against the stationary target, the fighter uses a wide grip through impact (about 67 cm in the refined version and 64 cm in the previous version), draws the shaft back and opens the lower hand to pass around the supporting fist. The feet exchange the lead as the fighter catches the axe in the opposite guard.

- Try **0.50×** speed and vary **Resistance** in the Target tab. The switch starts from the actual recoil once the follow-up window closes and the blade has slowed. **Recoil recovery** defaults to **550 ms** and is saved with the preset.
- Enable **Hit switch in Playtest**, press **F2** and left-click once. On a hit, let the mint window expire. Left-click during the blue buffer to cut from the new side. Press **F** during the mint window to take the original heavy in the current grip.
- Try **3.5 m** to miss. With only the hit switch enabled, the grip stays the same and the existing underhand follow-up remains available. Choose **Light cut** for the original Playback recovery. The Playtest switch is off on a normal launch.

![Light attack recovering from impact into the opposite grip](../../docs/screenshots/greataxe-recoil-transfer.png)

## Underhand into the opposite grip

Choose **Underhand → Grip change** in Playback. Both hands carry the blade over the shoulder. As the shaft drops toward the chest, the lower hand passes around the supporting fist and takes the upper grip. The feet exchange the lead as the fighter settles into the opposite guard. Select **Underhand** for the original recovery.

- Try **2 m** for a hit and **3.5 m** for a miss against the stationary target. At **0.55×** watch how far the blade travels behind the shoulder. **High recovery** starts at 950 ms. **Extra on miss** adds 250 ms by default. Both sliders are saved with the preset.
- Enable **High switch in Playtest**, press **F2**, then **Q**. Let the swing finish to change sides. Click without a direction during the blue buffer to attack from the new guard.
- Press **F** during the mint chain window to queue the grounded overhead. A hit takes the overhead in the original grip. A miss still takes the longer recovery.
- The high and low switches are independent and start off on a normal launch. With both enabled, a heavy chained into an underhand changes grip only after the underhand if the overhead does not follow.

![Underhand descending into the opposite grip](../../docs/screenshots/greataxe-high-transfer.png)

## Heavy into the opposite grip

Choose **Playback → Heavy → Grip change**. The first heavy uses the selected grip. At the bottom of the diagonal the supporting hand slides toward the butt, the other hand passes outside it, and the feet exchange the lead. The fighter settles in the opposite guard. Select **Heavy** for the original recovery.

- At **0.55×**, try the stationary target at **2 m** and **3.5 m**. The low switch takes **850 ms** after the follow-through by default. A miss carries farther and adds the heavy miss penalty, initially **300 ms**. Adjust **Low recovery** in the preview.
- Enable **Low switch in Playtest** and press **F2**. Press **F** once, let the swing finish, then click without a direction to use the new grip. A fresh attack can be buffered while the stance settles. Movement returns once both feet are planted.
- Press **F** during the mint chain window to take the existing underhand instead. It keeps the original grip. Uncheck **Low switch in Playtest** to restore normal recovery. This starts off. Presets save the switch and its duration.

![The low handoff after the diagonal heavy](../../docs/screenshots/greataxe-low-transfer.png)

## Grip change into a light

Choose **Playback → Grip change → Light** with **Right grip** selected. The right hand supports the axe while the left takes the higher grip. Watch the shaft pass forward of the face as the right foot steps through. The fighter finishes in left guard.

- Try **400 ms** for the transfer, **275 ms** of overlap and **0.27 m** of forward travel. The transfer adds eight frames at 60 Hz. The hands close before the light cut accelerates.
- Use **Hide target for close-up**, pause with **Space** and step with **Right arrow**. Compare the hand change around frames 12–18 with **Grip change → Heavy**. Each preview has independent settings.
- Select **Light cut** for the original entry and shared swing timings. The same transfer plays when a light opener changes sides in Playtest.

![The lower hand transfer as the right foot comes through](../../docs/screenshots/greataxe-grip-light.png)

## Grip change into a heavy

Choose **Playback → Grip change → Heavy** with **Right grip** selected. The right hand supports the shaft while the left passes outside it and takes the upper grip. The right foot steps through as the torso winds left. The strike finishes in left combat idle. The top selector sets the starting grip for each replay. Choose **Left grip** to reverse the sequence.

- Set speed to **0.65×** and enable **Hide target for close-up**. The target still registers hits. Press **Space** to pause and **Right arrow** to advance one frame.
- Under **Timing**, try **550 ms** for the transfer, **250 ms** of overlap and **0.40 m** of forward travel. This adds 300 ms to the standard heavy. Reduce overlap to delay the draw. Very short heavy preparations automatically limit the overlap so both hands close before the pull.
- Adjust **Step forward** to change how far the fighter advances during the transfer. Any extra **Forward travel** set on the original heavy still applies during the strike.
- Select **Heavy** for the original entry and shared attack timings. The same transfer plays when a heavy opener changes sides in Playtest.

![The new lead hand closing on the shaft during the left windup](../../docs/screenshots/greataxe-grip-heavy.png)

## Two recovery tests to try

### Overhead into light

1. With the stationary dummy at 2 m, hold **W**, left-click once and release **W**. The fighter steps into a grounded overhead.
2. Hold **D** during the downswing. The fighter should finish the strike before easing into a right strafe during the gold **MOVE** band.
3. When **BUFFER** appears above the dummy, left-click once. **NEXT** should show **Light cut**. The light attack starts automatically when the overhead finishes.
4. Repeat with **Input buffer** and **Overhead** both at **0 ms**. An early click is now ignored and strafing waits until the end. Restore the values and compare again at **1.00×**.

Holding **W** while left-clicking selects another overhead. Holding **S** while left-clicking selects a bash. Use **A** or **D** to move sideways while choosing a regular light or heavy attack.

### Front kick into heavy

1. Pause and open **Opponent**. Choose **Knight**, **Great axe**, **Heavy diagonal**, **From right**. Resume, face the knight and stay within 2.5 m.
2. At **Parry now**, press **A + right-click**, then release A. When the kick cue appears, right-click again.
3. As the foot returns, hold **A** or **D**. When **BUFFER** appears, press **F** once. Look for **NEXT · Diagonal heavy**. The kick should finish before the heavy starts. Check whether the pushback left the knight in reach.
4. Try **Front kick** at **0**, **100** and **200 ms**. Press **R** before each attempt. Compare how easily you can reposition after planting the foot.

## Tune the controls

The sliders count backwards from the end of recovery. Larger values open earlier. **0 ms** disables that feature. The simulation runs at 60 combat frames per second, so windows round up to a whole frame. Half speed gives you twice as much real time.

| Control | Default | What to watch |
| --- | ---: | --- |
| Input buffer | 175 ms | Blue band. One fresh input is remembered. The last valid press wins. |
| Light cut | 200 ms | How quickly you can strafe after passing up a combo |
| Heavy diagonal | 125 ms | Return through low guard. A miss still takes longer. |
| Underhand | 150 ms | Movement after the high finish |
| Overhead | 125 ms | Grounded opener and grounded combo finisher |
| Front kick | 200 ms | Repositioning once the kicking leg comes back |
| Shaft bash | 100 ms | Movement after the retreat steps |

- **RECOVERING** counts down to the first available control. **WASD** means you can move. **BUFFER** means you can queue an attack, directional parry or dodge. **NEXT** confirms the stored action. You can release the keys after pressing them.
- Movement uses held keys and builds up to walking speed. The gold band shows when movement can start. Recovery controls never shorten the strike or bypass the kick landing or bash footwork.
- The mint **Chain** window still controls special follow-ups. For example, press **F** during a missed light's reaction window for an underhand. Press **F** during the later blue band for a fresh heavy. A kick still requires a successful parry.
- In Playback, select a move, open **Recovery**, pause with **Space** and drag the timeline. **Right arrow** advances one frame. Some bands appear only after the outcome is known. Playback shows timing, while Playtest accepts your inputs.
- **Save** and **Load** keep recovery, timing, opponent and speed together in local presets A–C. Save to a spare slot before experimenting. **Reset tuning** resets all lab settings.

See the [full control list](../../README.md#greataxe-combat-lab) and [animation checklist](greataxe_checklist.md).
