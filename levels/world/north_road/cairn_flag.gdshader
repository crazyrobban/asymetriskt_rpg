shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://levels/world/wind.gdshaderinc"
#include "res://player/skin/palette.gdshaderinc"

// The upper and lower points of the swallowtail flutter out of phase.
// The two brass ties and the entire vertical hoist stay at rest.
void vertex() {
	vec2 anchor = MODEL_MATRIX[3].xz;
	float phase = dot(anchor, vec2(.271, .592));
	vec2 wind = wind_at(anchor, phase, TIME);
	float u = UV.x;
	float v = UV.y - .5;
	float gust = smoothstep(.08, .92, length(wind));
	float wave = u * 7.7 - TIME * 4.7 + phase + v * .79 + wind.x;
	float tip = 1. - abs(v * 2.);
	float flutter = 17. * u - 8.6 * TIME + 3.3 * v + .62 * sin(wave);
	float fold = .084 * sin(wave) + .022 * sin(flutter);
	VERTEX.x -= u * (.21 * tip + .066 * (1. - gust) + .025 * cos(wave));
	VERTEX.y += u * (-.112 + .114 * gust + .043 * sin(wave - .8) + .022 * u * sin(flutter));
	VERTEX.z += u * (fold + .23 * wind.y + .058 * sin(phase + TIME * 1.6));
	NORMAL = normalize(vec3(-fold - u * (.65 * cos(wave) + .38 * cos(flutter)),
		u * (.14 * cos(wave) + .15 * cos(flutter)), 1.));
}

void fragment() {
	vec2 p = (UV - vec2(.395, .5)) * vec2(1.47, 1.);
	vec2 edge = min(UV, 1. - UV) * vec2(1.47, 1.);
	float trim = abs(min(edge.x, edge.y) - .042);
	float diamond = abs(p.x) * 1.53 + abs(p.y);
	float crest = min(abs(diamond - .316), abs(diamond - .236));
	float star = abs(p.x) * .83 + abs(p.y) * .55 + 1.77 * min(abs(p.x), abs(p.y));
	float mark = min(min(trim, crest), star - .06);
	float aa = max(fwidth(mark) * .58, .001);
	float embroidery = 1. - smoothstep(.011 - aa, .011 + aa, mark);
	vec3 cloth = mix(vec3(.58,.051,.041), vec3(.83,.145,.074), .53 + .34*cos(10.*UV.x + UV.y));
	ALBEDO = albedo_from_swatch(mix(cloth, vec3(1.,.758,.35), embroidery));
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = .90 - .28 * embroidery;
}
