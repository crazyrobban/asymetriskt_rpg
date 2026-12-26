# Footstep clips

Each file contains one trimmed, non-looping footfall in mono Ogg Vorbis at 44.1 kHz.

| Bank | Source |
| --- | --- |
| Grass | `walk_on_grass_1.mp3` and `walk_on_grass_2.mp3` |
| Dirt | Six steps from `walk_on_gravel_several_sounds.mp3` |
| Stone | Six steps from `walk_on_concrete_several_sounds.mp3` |
| Wood | Four steps from `walk_on_wood.mp3` |
| Water | Seven splashes from `walk_in_water.mp3` |

Register additional clips in [player/footsteps.gd](../../../player/footsteps.gd). For a new floor, set the collision body's `footstep_surface` metadata to `grass`, `dirt`, `stone`, `wood` or `water`. Untagged floors use stone.

In Explore Valley, the terrain checks each foot's contact point against the river bounds and water level. Bridge decks have their own wood collider.
