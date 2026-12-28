# Great axe review · RPG-98

Use this sheet after each development pass. A tick means you have tried the move and would keep it. Leave a note beside anything that feels wrong. The [lab guide](README.md) covers controls and the [animation checklist](greataxe_checklist.md) tracks earlier experiments.

**Baseline** — d83d625, before cancellation work. The lab has attack chains, grip previews and configurable timing. The dodge during a grip change and general preparation cancellations are planned. An unchecked item below is a review target, not a claim that the move is playable.

## First five minutes

Start at **1×** in Playtest with the input guide on and a stationary target at **2 m**. Press **R** between trials. Try each exchange twice. Watch the fighter first, then the guide. Mint queues a combo. Blue queues a fresh action near the end of recovery.

1. **Weight and flow · available now.** Right-click for heavy, then right-click in each mint window. Watch the axe rise from the low finish, carry over the head and fall with the forward step. Where does it seem to lose its weight or stop unnecessarily?
2. **Grip dodge · after implementation.** Start right. Hold **A**, right-click, then press **Space** while the hands are switching. Release A. Look for an immediate step left, a secure left grip on landing and no leftover chop. Left-click without a direction. The next cut should come from the left.
3. **One cancellation · after implementation.** From the current grip, right-click then left-click early in preparation. Try **direction + Space** during the replacement light. It should finish. On a second attempt, let the light connect and right-click in the mint window. The regular follow-up should work.

If something looks wrong, repeat at **0.5×**. In Playback use **Space** to pause and **Right arrow** to step through a preview. Reproduce manual inputs in Playtest. Use **F3** to inspect settings. Save or export a baseline before changing one setting at a time.

## 1 · Attack refinement

- [ ] **Light** — Left-click. Look for a wider grip, a small slide and a cutting arc with a clear backswing. Does it still look like a poke? It should be quicker than the heavy.
- [ ] **Heavy diagonal** — Right-click. Watch for hips leading, braced elbows through contact, then shoulder rotation and natural extension. The axe should travel continuously from neck height past the opposite thigh, without sweeping sideways at the bottom.
- [ ] **Underhand** — Press **Q**. Watch the weight move through both steps. The hips should rise during the second step while the blade trails. Check for sideways drift, sliding soles or a hop.
- [ ] **Grounded overhead** — Hold **W** and click either button. Look for hands above the head, a modest arch, a planted step and nearly straight elbows at impact. Compare the direct and chained versions for reach.
- [ ] **Bash** — Hold **S** and click either button. Try a close hit and a clear miss. Look for staggered feet, forward force and a two-step retreat on contact.
- [ ] **Defence** — In Configuration, select **Parry** or **Dodge** and choose **Start drill**. Compare both sides and an overhead against the knight. Watch the legs and torso support the shaft. Check that the dodge moves in the intended direction.

## 2 · Chains and recovery

Try the same exchange at **2 m**, **2.5 m** and **3.5 m** as needed. Record the actual hit or miss. At close range, watch for the axe passing beyond the opponent.

- [ ] **Light hit → heavy** — Right-click during recoil. The hands should slide down smoothly as the body loads the heavy.
- [ ] **Light miss → underhand** — Press **Q** or right-click in the mint window. Follow the axe across and down into the rising cut. Watch for an abrupt stop or reversal.
- [ ] **Heavy → underhand** — Compare a hit and a miss. A hit should carry through. A miss should travel farther and leave the attacker exposed longer.
- [ ] **Underhand → grounded overhead** — Compare a hit and a miss. Only a hit should unlock the finisher. Look for the upper body starting forward while the axe still travels back.
- [ ] **Parry → kick** — Press **E** again after a catch. Check that the axe clears the leg and that the opponent ends up within useful heavy range. Try a failed parry too.
- [ ] **No follow-up** — Release the controls after each attack, bash, parry, kick and dodge. Watch for a snap into idle or a delay after the fighter looks ready. Try moving and queuing a fresh attack near recovery.
- [ ] **Additional routes when enabled** — Compare a second light after a hit and a regular attack after parry. Record whether each deserves a dedicated transition. A second light after a miss remains an open design question.

## 3 · Persistent grip and transitions

- [ ] **Both sides** — From right grip use **A + click**. From left grip use **D + click**. Repeat with both mouse buttons. The light exchange should be shorter. Check the supporting hand, wrist angle, shaft clearance and lead foot.
- [ ] **Keep the same grip** — Release direction and attack again. There should be no second exchange. A normal chained underhand should retain the grip even with a sideways direction held.
- [ ] **Recover on either side** — Compare same-grip and opposite-grip returns in Playback or use the Playtest switches in Configuration. Repeat after a hit and a miss. Watch for low recoil on light hit, continued travel on light miss, a low change after heavy and a high carry after underhand.
- [ ] **Overhead recovery** — Look for the rear heel taking weight and both hands drawing the axe in low before separating. Compare **Previous recovery** at frame 62 with default timing.
- [ ] **Automatic selection after integration** — Queue an opposite-side attack in the blue window. Check that the chosen side survives releasing the key and that the hands change exactly once.

## 4 · Cancellations after implementation

Use the first five minutes drills, then try the edge cases. **The main question is whether you can tell when you are committed without watching the guide.**

- [ ] **Timing** — Try the same input early in preparation, just before windup and just after it begins. Note any disagreement between the visible commitment and the accepted input.
- [ ] **Allowed targets** — During heavy preparation, separately try **direction + E**, **left-click**, **S + click** and **direction + Space**. Watch for a believable transition out of the partial draw. Check that the abandoned strike deals no damage.
- [ ] **Grip lock** — During a light and heavy grip exchange, try parry, light and bash. None should interrupt the handoff. Once both hands are secured, try again if preparation time remains. Check for unwanted delayed actions.
- [ ] **Dodge exception** — Dodge early, midway and late in the exchange. Repeat from both grips, sideways and backwards, including a dodge against the direction of the switch. Feet should respond promptly. The supporting hand should retain the axe. Land in the originally intended grip.
- [ ] **No repeated cancellation** — Try another dodge, parry or bash during the replacement move. Check that it stays committed. A valid combo or a buffered fresh attack during recovery is a separate case.
- [ ] **Dodge balance** — Compare a normal dodge and a cancellation dodge against the same incoming blow. Check whether evasion starts too early, how soon another dodge is available and whether an attack or parry is usable first. Cooldown values and any stamina penalty are provisional.
- [ ] **Reset and extremes** — Reset midway through a handoff, then repeat at the shortest and longest dodge settings. Check for a stuck hand, reversed direction, a disappearing axe or a leftover attack.

## Send back one line per issue

Copy this line and attach the exported JSON profile if you adjusted settings. A short clip or frame number is useful for visual problems.

| Build / speed | Grip / distance | Inputs and timing | Outcome | What felt wrong | Keep or change |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

Prioritise the first moment that felt wrong. A note such as “the rear foot lifted before the axe came in” is enough. You do not need to diagnose the animation or choose slider values.
