shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://levels/world/wind.gdshaderinc"
#include "res://player/skin/palette.gdshaderinc"

void vertex() {
	vec2 rest = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
	float phase = dot(rest, vec2(3.13,.77));
	vec2 gust = wind_at(rest, phase, TIME);
	float fold = phase + 7.6*TIME - 4.7*UV.y;
	float t = UV.y * UV.y;
	float roll = .42*gust.x + sin(fold)*(.066 + .095*abs(gust.x));
	VERTEX.z += t * roll;
	VERTEX.x += .19 * t * gust.y;
	VERTEX.y += t * (.88*roll*roll + .032*sin(1.63*fold));
	NORMAL.y -= UV.y * (.31*cos(fold) + 1.65*roll);
}

void fragment() {
	vec3 edge = mix(COLOR.rgb, vec3(.96,.72,.31), .6*(1.-smoothstep(.013,.029,abs(UV.y-.12))));
	ALBEDO = albedo_from_swatch(edge);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = .87;
}
