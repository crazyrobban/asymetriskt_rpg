shader_type spatial;
render_mode cull_disabled;

// The simulation grid runs from the left shoulder to the right hem corner.
uniform vec3 points[63];
uniform vec3 wool : source_color = vec3(0.514, 0.282, 0.176);
uniform vec3 leather : source_color = vec3(0.34, 0.19, 0.12);
uniform vec3 thread : source_color = vec3(0.78, 0.54, 0.27);

void vertex() {
	vec2 grid = UV * vec2(6.0, 8.0);
	ivec2 cell = min(ivec2(grid), ivec2(5, 7));
	vec2 f = grid - vec2(cell);
	int i = cell.y * 7 + cell.x;
	vec3 top = mix(points[i], points[i+1], f.x);
	vec3 bottom = mix(points[i+7], points[i+8], f.x);
	vec3 across = mix(points[i+1]-points[i], points[i+8]-points[i+7], f.y);
	vec3 outward = normalize(cross(bottom-top, across));
	// Preserve the low-poly folds between particles, including on the underside.
	float fold = cos(UV.x * TAU * 5.0) * (0.012 + 0.006 * UV.y);
	VERTEX = mix(top, bottom, f.y) + outward * fold * smoothstep(0.0, 0.16, UV.y);
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = dot(n, VIEW) > 0.0 ? n : -n;
	float edge = min(UV.x, 1.0 - UV.x);
	float hem = min(1.0 - UV.y, edge * 0.68);
	float seam = abs(hem - 0.042);
	float aa = max(fwidth(hem), 0.0001);
	vec3 fabric = mix(leather, wool, smoothstep(0.017-aa, 0.017+aa, hem));
	ALBEDO = mix(fabric, thread, 1.0 - smoothstep(0.005-aa, 0.005+aa, seam));
	ROUGHNESS = 0.94;
}
