shader_type canvas_item;

// Keep magnified armor clear of the last backpack column, stats and title.
// The portrait renders at twice the turntable's 540 px logical size.
void fragment() {
	vec2 edge = vec2(214., 246.) - abs(UV * 540. - vec2(270., 282.));
	float d = min(min(edge.x, edge.y), (edge.x + edge.y - 9.) * .707107);
	float coverage = smoothstep(-.55, .55, d);
	float frame = 1. - smoothstep(.57, 1.53, d);
	float corners = 1. - smoothstep(25., 41., edge.x + edge.y);
	vec3 brass = mix(vec3(.54,.413,.264), vec3(.96,.783,.495), corners);
	float shade = .47 + .53 * smoothstep(1., 19., d);
	vec4 content = vec4(COLOR.rgb * shade, max(COLOR.a, .75 * (1.-shade)));
	COLOR = mix(content, vec4(brass, .96), frame);
	COLOR.a *= coverage;
}
