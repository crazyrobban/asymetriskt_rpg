# Footstep clips

Each file contains one trimmed, non-looping footfall in mono Ogg Vorbis at 44.1 kHz.

| Bank | Source |
| --- | --- |
| Grass | `walk_on_grass_1.mp3` and `walk_on_grass_2.mp3` |
| Dirt | Six steps from `walk_on_gravel_several_sounds.mp3` |
| Stone | Six steps from `walk_on_concrete_several_sounds.mp3` |
| Wood | Four separate concrete steps with a short, hollow resonance added to simulate bridge planks |

To replace the simulated wood sounds, keep the filenames `wood_01.ogg` through `wood_04.ogg` and reimport in Godot. Register additional clips in [player/footsteps.gd](../../../player/footsteps.gd).

For a new floor, set the collision body's `footstep_surface` metadata to `grass`, `dirt`, `stone` or `wood`. Untagged floors use stone.
