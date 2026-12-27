shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://levels/world/wind.gdshaderinc"

uniform vec3 dye : source_color = vec3(0.055, 0.30, 0.36);

void vertex() {
	vec2 anchor = MODEL_MATRIX[3].xz;
	float phase = dot(anchor, vec2(0.346, 0.691));
	vec2 gust = wind_at(anchor, phase, TIME);
	float fold = sin(15.7 * UV.x + TIME * 1.7 + phase - UV.y * 3.4);
	VERTEX.z += UV.y * (0.075 * fold + 0.19 * gust.x);
	VERTEX.x += UV.y * UV.y * 0.24 * gust.y;
	VERTEX.y += UV.y * 0.058 * (1.0 + fold) + abs(UV.x - 0.5) * 0.55 * pow(UV.y, 4.0);
	NORMAL.x += UV.y * -0.38 * cos(15.7 * UV.x + TIME * 1.7 + phase - UV.y * 3.4);
}

void fragment() {
	vec2 pos = (UV - vec2(0.5, 0.41)) * vec2(1.0, 2.0);
	float angle = atan(pos.y, pos.x);
	float r = length(pos);
	float edge = min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y) * 2.0);
	float line = 1.0-smoothstep(0.010,0.023,abs(edge-0.058));
	float star = 0.155 + 0.168 * pow(0.5 + 0.5 * cos(angle*8.), 6.) +
			0.07 * pow(0.5 + 0.5 * cos(angle*4.), 6.);
	float seal = max(1.0-smoothstep(star-0.01,star,r),1.0-smoothstep(0.009,0.021,abs(r-0.236)));
	seal *= smoothstep(0.082,0.097,r);
	vec3 gold = OUTPUT_IS_SRGB ? vec3(1.,0.77,0.32) : vec3(1.,0.568,0.082);
	vec3 cloth = mix(dye,gold,max(line,seal));
	ALBEDO = cloth * (0.91 + 0.11*cos(16.0 * UV.x + 0.98 * UV.y));
	ROUGHNESS = 0.88;
}
