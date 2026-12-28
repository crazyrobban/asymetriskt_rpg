# Greataxe overhead

Open [Combat Lab](../combat_lab/combat_lab.tscn) with **F6**. Press **F2** to switch between Playback and Playtest. See [lab controls](../../README.md#greataxe-combat-lab) for combat speed, shared settings, chain windows and presets. Use **Animation Studies** to compare earlier swings and parries.

The shortcuts below refer to the original study panels.

[Watch the hit and miss](../../docs/screenshots/greataxe-overhead.mp4) or inspect the [loaded stance](../../docs/screenshots/greataxe-lift.png). For a live comparison, open `tools/combat_lab/preview_stage.tscn` in Godot 4.8 and press **F6**, then **W**. Set **Forward step** to zero to isolate the authored footwork. That slider moves the entire preview actor. Uncheck **Offset swing** to view the gameplay clip.

## Offset swing in the lab

Track the remaining attacks, finisher comparison and animation polish in the [great axe checklist](../combat_lab/greataxe_checklist.md).

The lab loads its own AnimationLibrary on the Warrior. It shares the gameplay grip solver and footwork. The overhead studies use 1,600 ms by default, except for the 1,820 ms end-grip swing. The offset preview adds a 200 ms **Slow pull** by default. Set it to zero for a direct comparison. Saved bottom hold values now control the slow pull. Presets without a duration load with zero extra time.

The lab opens on [**E Heavy**](../../docs/screenshots/greataxe-guard-heavy.mp4) in low guard with the dummy 2 m away. With **Loop** on, the fighter spends 1.25 s in guard before each swing. Turn it off and press **E** at any point in the weight shift. The hips turn first, the hands slide from 64 cm to 50 cm apart, and the axe joins **7 Grip** before the slow pull. Press **7** for the original heavy and **E** to return.

**E Heavy** starts with [solo recovery through low left guard](../../docs/screenshots/greataxe-low-return.mp4). With **Forward step** at zero, press **M** to compare a hit at 2.00 m with a miss at 2.60 m. Watch the upper hand slide up the shaft as the rear heel settles, then the front foot steps back. **Recovery** sets the return time from the low finish, initially 620 ms. A miss carries farther and takes another 300 ms.

Enable **U Underhand** to keep attacking from the low finish. [Compare a hit with a miss](../../docs/screenshots/greataxe-missed-heavy.mp4). With **Forward step** at zero, press **M** to switch between 2.00 m and 2.60 m. At 2.00 m both attacks connect. At 2.60 m the heavy misses and the underhand still reaches. The missed cut carries farther outside the left leg, adding 100 ms to brake the axe and 100 ms to load the legs before the usual lift. Try 2.80 m to miss both. Switch **U** off for the solo heavy or press **8** for the previous combo with the same timing on hits and misses.

Select [**L Light**](../../docs/screenshots/greataxe-light.mp4) for the light attack, grip changes and shaft bash. Press **F** for a light or **E** for a heavy from guard. From the left grip, the fighter switches back to the right before either attack.

Press **C** in playtest to toggle the [timing guide](../../docs/screenshots/greataxe-timing-guide.mp4). At 2 m, left-click and wait for **RMB NOW**. Right-click once per follow-up. Watch the light attack load the rear leg, draw the head about 81 cm behind the fighter and carry it around the right shoulder. The hips start forward while the axe is still moving back.

Press [**I Low guard**](../../docs/screenshots/greataxe-guard.mp4) to compare the two ready stances. The fighter keeps the wide grip, draws the hands closer to the body and bends the knees. Weight shifts between planted feet over two breaths. Use **V Front** for an unobstructed view. Turn **H**, **M** and **U** off and press **F** to see a single light return to guard. With **Loop** on, the light starts after a full idle cycle (2.6 s in the original guard or 7.2 s in low guard).

Press **Y** to open the [left parry drill](../../docs/screenshots/greataxe-left-parry.mp4) or return to the attack lab. Select **1** for a diagonal great axe or **2** for a horizontal greatsword. Both come from the defender's left. Watch the same step to the right with a different shaft angle calculated from each incoming path. The gold dot marks weapon contact.

The [front kick](../../docs/screenshots/greataxe-front-kick.mp4) starts enabled. After a successful short counter-sweep, the defender steps in on the right foot, lifts the left knee and draws the axe back to the right. Boot contact sends the opponent back 0.88 m. The drill ends in guard with the fighters 1.92 m apart, within reach of the heavy diagonal. The gold band shows the half-second parry stagger. A green tick marks kick contact.

In manual mode, press **Q** after the parry input to queue the kick or within the first quarter second after contact. Skip **Q** to recover normally. A failed parry cancels the follow-up. A missed kick leaves the opponent in place.

Press **C** to cycle through the [simple counter-sweep without a kick](../../docs/screenshots/greataxe-simple-parry.mp4), the [downward parry](../../docs/screenshots/greataxe-down-parry.mp4), the [full counter-sweep](../../docs/screenshots/greataxe-counter-sweep.mp4), the original parry and the front kick. The two short sweeps include the stagger.

Press **M** for manual timing. Hold **D** and right-click during the green window, or tap **F**. A deflection requires both timely input and contact between the blade and the clear shaft between the hands. Press **Space** to pause, **Right Arrow** to step, or **R** to replay. Drag with the left mouse button to orbit. The drill previews one parry direction and has no gameplay damage or riposte.

Press **Q** from guard in **L Light**. The [front foot push-off](../../docs/screenshots/greataxe-push-off.mp4) starts enabled. On contact the lead leg compresses, the heel rolls up and the fighter hops back low. The rear foot lands five frames before the lead foot. Toggle **K** to compare the [previous power bash](../../docs/screenshots/greataxe-power-bash.mp4) at the same distance. Toggle **P** to compare the [original shove](../../docs/screenshots/greataxe-bash.mp4). Try **1.15 m** for contact or **1.60 m** for a miss against the standard target. Use **G** to switch grips before either test. Only the shaft between the hands can push the dummy, with no cutting damage or automatic follow-up. **Tip trail** tracks the middle of the shaft.

A power bash hit staggers the dummy and sends the fighter into a short backward hop. A miss leaves the fighter grounded. Higher **Resistance** increases the hop and reduces pushback. **Stagger** sets the base push distance. With default settings, the fighter retreats 42 cm and the dummy moves 66 cm. The lab displays the separation gained until the next attack resets the spacing. Press **R** to reset immediately.

Press [**G Swap grip**](../../docs/screenshots/greataxe-swap.mp4) from either guard in **L Light**. The upper hand guides the axe upright as the lower hand opens and passes outside it. Switch **Loop** off to hold the new grip. Use **Space** and **Right Arrow** to inspect the handoff. **F** from left guard switches back before starting the existing right-handed light. A grip change cannot interrupt an attack or a combo.

[Watch the recoil and grip slide](../../docs/screenshots/greataxe-chain.mp4). **H Hit → heavy** automatically chains a successful light into the default **7 Grip** heavy. The transition takes 200–400 ms from contact to the start of the heavy windup, depending on resistance. Lower resistance gives the axe more time to travel across the body and come back. At the default 75%, look for the elbow bend on frames 26–29, the grip slide on frames 30–49 and the second hit on frame 109. Press **H** to disable the hit follow-up.

[Compare the low draw after a miss](../../docs/screenshots/greataxe-miss.mp4). **M Miss → heavy** starts enabled independently of **H**. Set the range to 2.50 m with both size sliders at 100%. After the light contact window closes, the hips turn first, the hands pull the shaft inward and the blade comes around low. The grip narrows as the axe moves to the right. With default timings the heavy starts on frame 57 and lands on frame 127. Set the range to 2.80 m to miss both swings. Turn both **M** and **U** off to recover directly from a missed light.

Press [**U Miss → underhand**](../../docs/screenshots/greataxe-rise.mp4) in **L Light**, then **F** to strike. At **2.50 m** with standard target size, the light misses, the heavy underhand connects and the fighter jumps into the overhead. With default timings the rear foot starts forward as the grip slides down. The underhand starts on frame 52. Only an underhand hit unlocks the landing strike. Try **2.80 m** to see a missed underhand recover to guard. **M** restores the previous miss transition. **H** still controls the follow-up on a light hit.

With **U** selected, **B Deep draw** switches between the two backhand windups. [Compare them at half speed](../../docs/screenshots/greataxe-draw.mp4). Press **F** after switching to replay the light. The deeper draw takes the axe head down and back alongside the left leg as the hips start the return. Switch **T** off to compare just the windups.

With **U** and **B** enabled, press [**T Steep**](../../docs/screenshots/greataxe-steep.mp4) to compare the two rising cuts. Press **F** after each switch. The steeper cut drives the hips up first and keeps the head low for a few more frames. At 2.50 m it hits on frame 88, one frame earlier than the previous cut. Both reach the same high finish and land the jumping overhead on frame 143.

The jumping overhead in **9 Triple**, **0 Leap** and **J Drive** also needs an underhand hit. **V Front** removes the target, so the fighter stays grounded. Orbit with the right mouse button to see a jump from the front with the target present.

[Compare light hits and misses](../../docs/screenshots/greataxe-impact.mp4). **Height** and **Width** adjust the lab raider and its capsule, anchored at the feet. At 2 m try 60% for both to miss, then 135% height and 150% width for an earlier hit. The weapon sweep determines where the arms and torso begin decelerating. **Resistance** controls the remaining travel, independently of **Hitstop**. At 0% a hit still registers and the full swing plays. Pause after contact and move the resistance slider to compare the pose and tip trail without registering another hit. Other styles use the original target size.

Press [**J Drive**](../../docs/screenshots/greataxe-drive.mp4) for the heavy combo. The hips turn first, the chest folds forward and the axe descends while both feet are in the air. Contact and the left foot plant coincide on frame 171 at the default range. The rear ankle settles over the next six frames and the hips sink another 22 cm. The head and hands ease back to guard at different rates. Pause with **Space** and switch between **J** and **0** on frame 171 to compare the two strikes.

Press [**0 Leap**](../../docs/screenshots/greataxe-leap.mp4) for the original timing. The [high overhead](../combat_lab/leap.gd) uses 26 airborne frames and a 45 cm forward jump. The fighter shifts weight back during the rising cut to clear the lower elbow, then brings the hands above the forehead. At the apex on frame 158 the axe trails behind the shoulders. The chest starts forward while the shaft is still nearly horizontal. The lead foot lands at frame 171, four frames before the third hit. Rotate the camera with the right mouse button to inspect the movement from the side.

Press [**9 Triple**](../../docs/screenshots/greataxe-triple.mp4) for the shorter jump. The rear foot steps forward during the diagonal follow-through and plants as the knees compress. The axe follows **8 Combo** through frame 120. The legs then start loading for the [jumping overhead](../combat_lab/bound.gd) while the axe is still rising. The hands close from 46 cm apart to 14 cm by frame 152, with the lower palm about 8 cm from the butt. The fighter arches back, bounds 39 cm forward and lands on the left foot at frame 163. The third hit connects on frame 167, followed by a low finish and a two-step recovery at the new position. These frame numbers assume default timings and exclude hitstop. The lab records each hit separately.

Press **8 Combo** for the original two-hit sequence. [Watch the two swings](../../docs/screenshots/greataxe-combo.mp4) at full speed and from the front at 0.4×. The combo uses the **7 Grip** opener through the low finish on frame 80. The right foot advances about 42 cm and plants on frame 98 as the knees compress. Over the next ten frames the hips rise about 16 cm while the axe head rises only 4 cm. The underhand cuts at 32 degrees from vertical, compared with 39 degrees on the opening slash. The upper hand moves out to 55 cm, then slides back to 46 cm as the opposite cutting edge accelerates upwards. Both attacks use the full-length axe. Each has its own contact window, with default hits on frames 68 and 115 and a high finish above the right shoulder near frame 132.

The gold timeline mark follows edits to the opening slash. The underhand takes the place of solo recovery. Its phase durations and blade angles are in [underhand.gd](../combat_lab/underhand.gd). Press **Space** and **Right arrow** to inspect the transition, or **7** to compare the solo recovery. Set the target to 2.8 m to see both attacks miss at the default forward step.

**7 Grip** preserves the solo strike. [Watch the end-grip swing](../../docs/screenshots/greataxe-end-grip.mp4). Both hands sit 50 cm farther down the haft than in **6 Slash**, placing the left hand 7.7 cm from the butt. The same 9 cm slide brings the hands to 41 cm apart. After contact on frame 68, the torso keeps turning as the blade slows outside the left foot near frame 80. Follow-through takes 210 ms and recovery takes 620 ms. The lab saves these timings separately. Pause and press **6** or **7** to compare the two grips.

**6 Slash** keeps the original shorter reach. [Watch the braced slash](../../docs/screenshots/greataxe-braced-slash.mp4) at full speed and from the front at 0.4×. The [slash script](../combat_lab/braced_slash.gd) uses the pelvis and foot tracks from the rehearsal with a separate windup and cut. The axe starts at waist height and travels low around the right hip as the torso winds back. The lower hand stays anchored while the upper hand slides 9 cm toward it during acceleration. The hands start 50 cm apart and hold 41 cm through the cut. The blade settles into a plane inclined 39 degrees from vertical before the lift. From the foot plant on frame 63 through the low finish on frame 74, the chest and axe turn together. The hips sink along the plane so the blade continues down outside the left foot. At 1.5 m the short slash hits on frame 68. At 2.05 m it misses. Pause with **Space** and switch between **5** and **6** to compare elbow movement. Changing style keeps the selected distance.

**5 Finish** preserves the previous overhead. [Watch the strike at full speed and in slow motion](../../docs/screenshots/greataxe-body-driven.mp4). It uses the same Blender clip as **4 Body**. In [body_study.gd](../combat_lab/body_study.gd), the shaft rotates around the hand targets with a 26 cm grip. A small adjustment at the crest keeps the right elbow bent and the shaft clear of the face. The armed swing adds 62° of chest rotation to the rehearsal during the cut. The elbows fold as the fighter draws the shaft closer. At 1.9 m the edge enters at neck height on frame 67 and continues diagonally past the opposite thigh. The axe bottoms out on frame 74 about 87 cm outside the left foot and 32 cm ahead of it. Press **V** for a front view without the target or hitstop. Press **V** again to restore the previous angle and contact at the same frame. Enable **Tip trail** to inspect its path.

**4 Body** hides the weapon and target. [Watch the rehearsal at full speed and 0.4×](../../docs/screenshots/greataxe-body-study.mp4). At the default timings the lead foot steps forward 12 cm and plants on frame 63. The hips have turned 41° forward while the chest remains turned 32° back with a 5° backward lean. Step through frames 60–67 to check that the hands accelerate past the head as the right shoulder comes forward. From frames 65 to 74 the midpoint between the hands descends about 27° from vertical in front view. The lead knee absorbs the weight while the shoulder continues down and forward. Step through frames 70–74 to inspect the slowdown beside the left leg. The hand targets follow the chest at a fixed radius. The live readout shows the hip and chest angles and lead foot height. This preview skips contact, hitstop and the weapon trail. Pause with **Space** and switch between **4** and **5** to compare the same frame.

Edit the independent pelvis, chest, foot and arm keys in [body_study.py](body_study.py). Run this command from the project root and reimport in Godot to rebuild just the body clip.

```sh
blender --background --factory-startup -noaudio --python-exit-code 1 --python tools/overhead/build.py -- --body
```

[Compare Compact and Extended](../../docs/screenshots/greataxe-comparison.mp4) at full and half speed. **2 Long** retains the original lab swing. **1 Close** uses the same Blender clip and adds a Godot adjustment after the crest in `loaded_swing.gd`. The hands open to 42.5 cm apart through contact. The shaft passes beside the ribs as the elbows flex. Both versions use the actual weapon transform for hit detection. Switching styles while paused replays the strike to the same frame, including collision checks.

**3 Turn** shows the earlier rotational strike. The Warrior loads the rear leg, lifts the front foot roughly 13 cm and plants on frame 63. The hands hold their spacing through the cut. The chest turns and pitches forward while the elbows stay slightly bent. At 1.9 m the leading edge travels about 28° from vertical, crossing the base of the neck, torso and opposite upper thigh on frames 65–67. The 15 ms impact pause holds one frame at 60 Hz. The right shoulder leads as the blade settles low on the left. The solo recovery lifts the blade on that side before returning to guard. [Watch the planted strike](../../docs/screenshots/greataxe-braced.mp4) or [inspect the cut from three angles](../../docs/screenshots/greataxe-braced.png).

The default windup takes 400 ms. The lab finds the low point on the edited timing curve and eases the blade into a continuous backward arc. The Warrior pushes off the rear leg, turns the hips and then opens the chest. The hands lift the haft while the axe head creeps through the low point. As the blade gathers speed, the pose blends back into the authored lift. The clock includes this extra time and excludes hitstop.

The offset keys take the blade low behind the right hip at frame 17. The chest arches and the hips drive forward as the haft passes the right shoulder. The lab starts checking contact at pose 34% when the blade comes forward. The left foot stays planted through the strike. The right heel lifts as the hips turn and the right shoulder drives through the target. [Watch the hit and the unobstructed swing](../../docs/screenshots/greataxe-follow-through.mp4).

At pose 0.58 (around lab frame 80 with the default timings), the blade finishes outside the left foot. The hands widen on the shaft without switching sides. Use [the extended low-left pose](../../docs/screenshots/greataxe-low-left.png) as the starting point for the planned underhand transition. The current clip continues to the shared ready stance.

Run the following command to regenerate just `tools/combat_lab/offset.glb`, then import and test as below.

```sh
blender --background --factory-startup -noaudio --python-exit-code 1 --python tools/overhead/build.py -- --offset
```

## Edit and rebuild

The Blender source is [build.py](build.py). Run from the project root using Blender 5.3. The script starts from an empty scene and exports just the animated controls. Use a background process to keep other Blender work open.

```sh
blender --background --factory-startup -noaudio --python-exit-code 1 --python tools/overhead/build.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/arsenal.gd
godot --headless --path . --fixed-fps 60 --script tests/combat_lab.gd
godot --headless --path . --fixed-fps 60 --script tests/weapon_contact.gd
```

Commit the source and `player/greataxe_overhead.glb` together. Keep the AnimationLibrary import at 100 fps. Source frames 0 through 100 represent normalized pose progress. The six combat phase durations determine elapsed time in game. Frame 23 is the raised axe, 30 plants the lead foot, 41 brings the edge through, 57 settles the hips and 92 returns to guard.

- **Body** translates the hips relative to the ready stance and rotates the chest. The leg solver converts vertical travel into knee bend.
- **LeadFoot** lifts and advances the left ankle relative to its starting point. The rear ankle stays anchored.
- **Haft** drives the midpoint of the palms and orients the shaft and edge. Godot adjusts hand spacing and solves arm reach for each body size.

The animation is sampled before weapon collision on both the player and the visual replica. Only the local player traces the weapon. Contact feedback can briefly hold the pose in the lab. Hits and misses share the same follow-through.
