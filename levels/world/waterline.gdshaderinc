uniform float water_level;

// The mirror is the only camera that hides the river layer (layer 2).
void clip_submerged(uint layers, float height) {
	if ((layers & 2u) == 0u && height < water_level) {
		discard;
	}
}
