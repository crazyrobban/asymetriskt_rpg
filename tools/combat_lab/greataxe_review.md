# Great axe review · RPG-98

Use this sheet after each development pass. A tick means you have tried the move and would keep it. Leave a note beside anything that feels wrong. The [lab guide](README.md) covers controls and the [animation checklist](greataxe_checklist.md) tracks earlier experiments.

**Pass 1 · motion** — Compare the wider light draw and 5.8 cm slide, reduced heavy hand travel with more shoulder turn, and earlier rising edge. The two steps still cover up to 88 cm, shortened at close range. Bash and defence retain the established choreography.

**Pass 2 · chains** — On a light hit try LMB during recoil. On a miss use Q or F instead. After a successful parry release direction and try LMB, F or a fresh RMB press. Compare the timing of the counter with the opponent's recovery. The rising edge now carries into the grounded overhead before the step.

**Pass 3 · grip** — Hold the opposite A or D through the end of the cut to recover on that side. Release before the return to keep the current grip. Compare with forced returns on the Recovery tabs. During a blue buffer press A or D with LMB or F and release immediately. Watch the grip indicator, then click without direction to verify persistence.

**Pass 4 · cancellations** — With Balanced selected, try a single replacement during preparation or a defensive cancel in early windup. A committed chain or replacement cannot be cancelled. Try dodging while the hands exchange during an opener and during the middle of an ordinary opposite-side return. Default dodge cooldown begins on landing and lasts 21 ticks, plus 9 on cancellation. It only limits another dodge. Stamina is outside this lab pass.

**Compare versions** — Open **F3 → Combat rules → Cancellations → Rules**. Select **Previous moveset** for the d83d625 baseline or **Refined moveset** for this pass. Press **Esc** then **R** in Playtest. Keep speed and distance unchanged between attempts. Unchecked boxes are for your playtest.

**Please decide** whether holding A or D at recovery makes strafing change grip too often. Turn off **A / D selects recovery grip** to compare. Also try the default 350 ms dodge cooldown against the 500 ms cancel dodge. Does the longer delay discourage repeated dodging without making the fighter feel stuck?

## First five minutes

Start at **1×** in Playtest with the input guide on and a stationary target at **2 m**. Press **R** between trials. Try each exchange twice. Watch the fighter first, then the guide. Mint marks a combo. Blue **BUFFER** queues a fresh action near the end of recovery. Blue **CANCEL** replaces an opener.

1. **Weight and flow · available now.** Press F for heavy, then press F in each mint window. Watch the axe rise from the low finish, carry over the head and fall with the forward step. Where does it seem to lose its weight or stop unnecessarily?
2. **Grip dodge.** Start right. Hold **A**, press F, then press **Space** while the hands are switching. Release A. Look for an immediate step left, a secure left grip on landing and no leftover chop. Left-click without a direction. The next cut should come from the left.
3. **One cancellation.** From the current grip, press F then left-click early in preparation. Try **direction + Space** during the replacement light. It should finish. On a second attempt, let the light connect and press F in the mint window. The regular follow-up should work.

If something looks wrong, repeat at **0.5×**. In Playback use **Space** to pause and **Right arrow** to step through a preview. Reproduce manual inputs in Playtest. Use **F3** to inspect settings. Save or export a baseline before changing one setting at a time.

## 1 · Attack refinement

- [ ] **Light** — Left-click. Look for a wider grip, a small slide and a cutting arc with a clear backswing. Does it still look like a poke? It should be quicker than the heavy.
- [ ] **Heavy diagonal** — Press F. Watch for hips leading, braced elbows through contact, then shoulder rotation and natural extension. The axe should travel continuously from neck height past the opposite thigh, without sweeping sideways at the bottom.
- [ ] **Underhand** — Press **Q**. Watch the weight move through both steps. The hips should rise during the second step while the blade trails. Check for sideways drift, sliding soles or a hop.
- [ ] **Grounded overhead** — Hold **W** and left-click. Look for hands above the head, a modest arch, a planted step and nearly straight elbows at impact. Compare the direct and chained versions for reach.
- [ ] **Bash** — Hold **S** and left-click. Try a close hit and a clear miss. Look for staggered feet, forward force and a two-step retreat on contact.
- [ ] **Defence** — In Configuration, select **Parry** or **Dodge** and choose **Start drill**. Compare both sides and an overhead against the knight. Watch the legs and torso support the shaft. Check that the dodge moves in the intended direction.

## 2 · Chains and recovery

Try the same exchange at **2 m**, **2.5 m** and **3.5 m** as needed. Record the actual hit or miss. At close range, watch for the axe passing beyond the opponent.

- [ ] **Light hit → heavy** — Press F during recoil. The hands should slide down smoothly as the body loads the heavy.
- [ ] **Light miss → underhand** — Press **Q** or press F in the mint window. Follow the axe across and down into the rising cut. Watch for an abrupt stop or reversal.
- [ ] **Heavy → underhand** — Compare a hit and a miss. A hit should carry through. A miss should travel farther and leave the attacker exposed longer.
- [ ] **Underhand → grounded overhead** — Compare a hit and a miss. Only a hit should unlock the finisher. Look for the upper body starting forward while the axe still travels back.
- [ ] **Parry → kick** — Hold right-click through contact and confirm the kick waits. Release the mouse button and right-click again while the prompt is visible. Try with and without a direction. Check that the axe clears the leg and that the opponent ends up within useful heavy range. Try a failed parry too.
- [ ] **No follow-up** — Release the controls after each attack, bash, parry, kick and dodge. Watch for a snap into idle or a delay after the fighter looks ready. Try moving and queuing a fresh attack near recovery.
- [ ] **Additional routes** — Compare a second light after a hit and a regular attack after parry. Record whether each deserves a dedicated transition. A second light after a miss remains an open design question.

## 3 · Persistent grip and transitions

- [ ] **Both sides** — From right grip use **A + left-click**. From left grip use **D + left-click**. Repeat with F for heavy attacks. The light exchange should be shorter. Check the supporting hand, wrist angle, shaft clearance and lead foot.
- [ ] **Keep the same grip** — Release direction and attack again. There should be no second exchange. A normal chained underhand should retain the grip even with a sideways direction held.
- [ ] **Recover on either side** — Compare same-grip and opposite-grip returns in Playback or use the Playtest switches in Configuration. Repeat after a hit and a miss. Watch for low recoil on light hit, continued travel on light miss, a low change after heavy and a high carry after underhand.
- [ ] **Overhead recovery** — Look for the rear heel taking weight and both hands drawing the axe in low before separating. Compare **Previous recovery** at frame 62 with default timing.
- [ ] **Automatic selection** — Queue an opposite-side attack in the blue window. Check that the chosen side survives releasing the key and that the hands change exactly once.

## 4 · Cancellations

Use the first five minutes drills, then try the edge cases. **The main question is whether you can tell when you are committed without watching the guide.**

- [ ] **Windup timing** — From a right grip at half speed, press F and watch the blue cue. Try direction + Space while both options show. Reset, repeat and use direction + right-click when only parry remains. On the default heavy, both work at frame 16, only parry works at 21 and neither works at 22.
- [ ] **Late parry** — Compare a parry during preparation with one near 40% windup. Watch the feet and the shaft as the body unwinds. Against the knight, check whether up to 100 ms of added startup feels fair. The active window should stay the same length.
- [ ] **Per-attack settings** — Open **F3 → Combat rules → Cancellations → Windup**, pick one attack and try 0% and 100%. Compare the other attacks. Reset this tab before returning to the defaults. For bash, watch the short drive before the foot plants. Contact ends the option immediately.
- [ ] **Allowed targets** — During heavy preparation, separately try **direction + right-click**, **left-click**, **S + left-click** and **direction + Space**. Watch for a believable transition out of the partial draw. Check that the abandoned strike deals no damage.
- [ ] **Grip lock** — During a light and heavy grip exchange, try parry, light and bash. None should interrupt the handoff. Once both hands are secured, try again if preparation or windup time remains. Check for unwanted delayed actions.
- [ ] **Dodge exception** — Dodge early, midway and late in the exchange. Repeat from both grips, sideways and backwards, including a dodge against the direction of the switch. Feet should respond promptly. The supporting hand should retain the axe. Land in the originally intended grip.
- [ ] **No repeated cancellation** — Try another dodge, parry or bash during the replacement move. Check that it stays committed. A valid combo or a buffered fresh attack during recovery is a separate case.
- [ ] **Dodge balance** — Compare a normal dodge and a cancellation dodge against the same incoming blow. Check whether evasion starts too early, how soon another dodge is available and whether an attack or parry is usable first. Cooldown values are provisional. There is no stamina charge in the lab.
- [ ] **Reset and extremes** — Reset midway through a handoff, then repeat at the shortest and longest dodge settings. Check for a stuck hand, reversed direction, a disappearing axe or a leftover attack.

## 5 · Compare the cancellation rules

Open **Cancels** beside **Recovery**. Keep the same attack timings, range and speed. Save your changes to a slot before switching presets. Start with **Balanced** and return to it after testing.

- [ ] **Commitment** — Compare Committed, Deliberate and Balanced. Try to parry early in preparation and again just after windup begins. Which preset makes the point of commitment easiest to feel?
- [ ] **Recovery** — Compare Balanced with Responsive. Try a light during a heavy return. Watch for an immediate replacement versus a buffered action. Check for an abrupt change in foot position.
- [ ] **Repeated inputs** — Choose Free combat and use heavy → light → bash. Then turn repeats off and compare. Can you avoid the consequences of a bad swing too easily?
- [ ] **Individual transitions** — In **F3 → Combat rules → Cancellations → Transitions**, choose Heavy diagonal and change only the parry blend. Try 3 and 10 ticks. Watch the shaft and front foot. Check that dodge timing stays unchanged.
- [ ] **Sharing** — Save a custom setup, load another preset, then restore yours. Export the JSON with your feedback. Include the starting attack, replacement and the first frame that felt wrong.

## 6 · Active sparring

- [ ] **Trade hits** — Start a heavy just before the knight's light. Check whether the heavy continues after damage. Watch both health bars.
- [ ] **Cancel under pressure** — In F3 → Opponent → Attack mix, isolate heavy attacks from your right. Compare Balanced with Committed using A + right-click during your own heavy windup. Note whether the cue is readable at normal speed.
- [ ] **Spacing** — Try 1.6 m, 2 m and 2.4 m. Watch whether the blade passes behind you at close range. Check the knight's steps after a shaft bash and a parry into kick.
- [ ] **Repeatability** — Turn on unlimited health in Combat rules → Health & damage → Rounds. Press R between tests. Export the profile with feedback so the seed, spacing and timing settings travel together.

## 7 · Knight defence

- [ ] **Read the cue** — Open **F3 → Opponent → Knight defence** and enable the decision guide. Compare a right heavy, a left heavy from right grip, an overhead and Q. Does the knight respond to the visible draw rather than the grip switch?
- [ ] **Bait a parry** — Set aggression to 0% and parry preference to 100%. Cancel a heavy into a dodge after the knight sees the deep draw. Watch whether the knight commits and leaves time to punish the miss.
- [ ] **Test evasions** — Set parry preference to 0%. Compare a step back against a diagonal with a sidestep against an overhead. Try it near the arena boundary. Look for foot sliding or an impossible second dodge.
- [ ] **Check fairness** — Restore aggression and compare Balanced and Committed. Is a committed knight still vulnerable? Does it occasionally misread a fast light? Switch defence off to compare the original behaviour. Save the profile with feedback.

## Automated checks

The transition suite passed 4,730 checks across both grips. It covers five presets, 20 replacement pairs, commitment, repeat inputs, opening and recovery handoffs, the exact catch, missed parries, cooldowns, extreme dodge timings and reset. The Playtest, workbench and configuration suites passed with both movesets. The animation studies, parry lab, smoke, arsenal, weapon contact, locomotion and shield tests passed too. Please judge weight, silhouette, foot sliding and whether the cues leave enough reaction time.

## Send back one line per issue

Copy this line and attach the exported JSON profile if you adjusted settings. A short clip or frame number is useful for visual problems.

| Build / speed | Grip / distance | Inputs and timing | Outcome | What felt wrong | Keep or change |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

Prioritise the first moment that felt wrong. A note such as “the rear foot lifted before the axe came in” is enough. You do not need to diagnose the animation or choose slider values.
