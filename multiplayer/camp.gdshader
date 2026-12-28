shader_type canvas_item;
render_mode unshaded;

// Only vary the light cast by the campfire and lantern on nearby objects.
void fragment() {
	vec3 base = texture(TEXTURE, UV).rgb;
	vec2 aspect = vec2(1.7778, 1.);
	vec2 offset = (UV - vec2(.732, .752)) * aspect;
	float fire = 1. - smoothstep(.015, .281, length(offset));
	float lamp = 1. - smoothstep(.012, .077, length((UV - vec2(.849, .521)) * aspect));
	float warmth = .52 + .26 * sin(7.5 * TIME) + .11 * sin(17.47 * TIME) + .09 * cos(4.76 * TIME);
	base += vec3(.145, .054, .009) * (fire * warmth + lamp * (.7 + .28 * sin(3.43 * TIME)));
	float shade = .93 - smoothstep(.12, .57, UV.x) * .93;
	COLOR = vec4(mix(base, vec3(.021, .051, .082), shade * .82), COLOR.a);
}
