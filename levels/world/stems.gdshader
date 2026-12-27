shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled;
#include "res://levels/world/wind.gdshaderinc"

// The first few centimetres are buried. Only the upper stem bends, leaving
// individual heads of grain, reeds and petals free to trail the gust.
void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float phase = dot(base.xz, vec2(7.21, 2.4));
	float h = max(0.0, VERTEX.y - base.y);
	vec2 wind = wind_at(base.xz, phase, TIME) * 0.18;
	VERTEX.xz += wind * h * smoothstep(0.0, 0.81, h);
	VERTEX.y -= h * dot(wind, wind) * 0.5;
	COLOR.rgb *= mix(0.57, 1.0, smoothstep(-0.15, 0.38, h)) + 0.09 * sin(phase);
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(VIEW_MATRIX[1].xyz + n * 0.44);
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
