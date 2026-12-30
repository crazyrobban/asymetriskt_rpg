shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform sampler2D still : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
	// Undo the highlight packing in tools/loot/preview.gd before Godot applies bloom.
	vec4 pixel = texture(still, UV);
	float gain = 1.0 + 7.0 * (1.0 - pixel.a);
	ALBEDO = pixel.rgb * gain;
}
