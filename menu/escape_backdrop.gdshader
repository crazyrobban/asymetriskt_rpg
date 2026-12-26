shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	// Blend the softened scene over the live frame as the menu fades in.
	vec3 scene = textureLod(screen, SCREEN_UV, 2.4).rgb;
	float edge = smoothstep(0.0, 0.72, distance(UV, vec2(0.5)));
	vec3 shade = mix(vec3(0.021, 0.048, 0.082), vec3(0.01, 0.022, 0.045), edge);
	COLOR = vec4(mix(scene, shade, 0.68 + 0.22 * edge), COLOR.a);
}
