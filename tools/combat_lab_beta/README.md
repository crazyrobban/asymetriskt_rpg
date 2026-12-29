# Combat Lab Beta · Actions

Run [combat_lab_beta.tscn](combat_lab_beta.tscn) with F6 in Godot 4.8 or launch from the repository root.

```sh
godot --path . tools/combat_lab_beta/combat_lab_beta.tscn
```

[View the Actions editor](../../docs/screenshots/combat-lab-beta.png)

Choose a great axe action on the left. Drag the stage to orbit, scroll to zoom, and turn on **Axe trail** to inspect the full swing. The inspector scrolls independently. Click a heading to collapse it. Combos, Config and Playtest are placeholders in this beta.

## Compare a hit and a miss

1. Choose **Diagonal heavy**, pause with Space and scrub to the white contact dot. The orange bar shows when the attack can hit.
2. Open **Preview setup** and change the dummy distance from 2 m to 3.5 m. Check how the extra recovery on a miss changes the timeline.
3. Return to 2 m and drag a white divider in the animation row. It transfers time between adjacent phases. Use the numeric fields to change durations individually.
4. Adjust **Hit window** to narrow the eligible blade arc. The percentages refer to the original contact arc. **Combo window** percentages refer to the time before handoff. Drag the white combo handles for frame-level changes. The default light cut uses a reaction deadline instead, with separate times for hits and misses.

The timeline samples the existing lab rig at 60 Hz. It includes the draw before an underhand, the parry before a kick and the actual return after contact. Animation inspection skips hitstop and effects. Cancel tracks show when a parry or dodge would be accepted in the equivalent live stance. The movement track shows when footwork can resume. Defensive durations use frames.

Space toggles playback, Left and Right step one frame, and Home returns to the start. Use the numeric fields outside the timeline for precise values. Click the preview to leave a text field.

**Save** and **Load** use three local slots in `user://combat_lab_beta_actions.cfg`. A slot includes the full set of actions, grip, playback speed and dummy settings. **Reset all** restores the working values without erasing slots. The stable lab and game keep their own settings.

## Regression check

```sh
godot --headless --path . --fixed-fps 60 --script tests/combat_lab_beta.gd
```
