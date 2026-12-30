shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

uniform int form;
uniform float radius;
uniform float lead_slope;
uniform float distance_limit;
uniform float progress : hint_range(0.0, 1.0);
uniform float release : hint_range(0.0, 1.0);
uniform vec3 floor_circle = vec3(0.0);
varying vec2 point;
varying vec2 world_point;

void vertex() {
	point = vec2(VERTEX.x, -VERTEX.z);
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float line(float d, float half_width) {
	float px = min(0.08, max(0.008, fwidth(d)));
	return 1.0 - smoothstep(half_width - px, half_width + px, abs(d));
}

void fragment() {
	vec2 p = point;
	float r = length(p);
	float arc = atan(p.x, p.y + 0.00001);
	float edge = radius - r;
	float glyph = 0.0;
	float flash = 0.0;
	float opacity = 1.0 - release;
	float charged = progress * progress;
	if (form == 0) {
		// The advancing accent sweeps from the wielder's right to left.
		// The first ten degrees pass overhead as the blade descends.
		edge = min(edge, p.y - max(0.0, p.x) * lead_slope);
		float repeat = abs(fract(arc * 9.0 / PI + 0.5) - 0.5);
		glyph = line(repeat - 0.20 * (radius - r), 0.024) *
				smoothstep(radius - 1.08, radius - 0.38, r);
		glyph += line(radius - 0.30 - r, 0.015);
		flash = line(r - radius * progress, 0.048);
		float passed = clamp((radians(80.0) - arc) / radians(170.0), 0.0, 1.0);
		opacity = smoothstep(release - 0.2, release + 0.035, passed);
	} else if (form == 1) {
		edge = min(radius - abs(p.x), min(p.y, distance_limit - p.y));
		float chevron = abs(fract((p.y + abs(p.x) * 0.8) * 0.68 - progress + 0.5) - 0.5);
		glyph = line(chevron, 0.027) + line(edge - 0.19, 0.016);
		flash = line(abs(p.x) - radius * (1.0 - progress), 0.035);
		opacity = smoothstep(release - 0.06, release + 0.012, p.y / max(0.01, distance_limit));
	} else {
		// A rotating, three-pronged seal contracts onto the locked landing spot.
		float angle = arc + 0.85 * progress;
		float tooth = cos(angle * 3.0);
		float spoke = abs(sin(1.5 * angle)) * r;
		glyph = line(spoke, 0.03) * (1.0 - smoothstep(radius * 0.62, radius * 0.93, r));
		glyph += line(r - radius * (0.46 + 0.17 * tooth), 0.032);
		glyph += line(r - radius * 0.79, 0.015);
		flash = line(r - radius * (1.0 - progress), 0.045);
	}
	float outer = line(edge, 0.043);
	float body = smoothstep(-0.02, 0.03, edge);
	float fire = smoothstep(-0.18, 0.0, edge) * (1.0 - smoothstep(0.0, 0.31, edge));
	float hot = clamp(outer + body * (0.7 * glyph + flash), 0.0, 1.0);
	if (floor_circle.z > 0.0) {
		opacity *= smoothstep(0.0, 0.05, floor_circle.z - distance(world_point, floor_circle.xy));
	}
	vec3 fill = mix(vec3(0.47, 0.006, 0.0), vec3(0.78, 0.045, 0.006), charged);
	vec3 accent = mix(vec3(1.45, 0.28, 0.026), vec3(2.3, 0.84, 0.18), charged);
	ALBEDO = mix(fill, accent, hot) + fire * vec3(0.39, 0.082, 0.005);
	ALPHA = clamp((0.26 + 0.12 * charged) * body + 0.40 * fire + 0.80 * hot, 0.0, 0.95) * opacity;
}
