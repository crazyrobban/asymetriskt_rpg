shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// One batch of soft contact shadows. A rounded rectangle for the bar rail,
// ellipses for chair legs, table feet, crockery and tankards.
varying flat vec3 falloff;

void vertex() {
	falloff = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	vec2 p = abs(2. * UV - 1.);
	float d = mix(length(p), length(p*p*p), falloff.z);
	float mask = 1. - smoothstep(falloff.y, 1., d);
	ALBEDO = vec3(.016, .006, .004);
	ALPHA = mask * falloff.x;
}
