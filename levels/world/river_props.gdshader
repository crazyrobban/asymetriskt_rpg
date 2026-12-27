shader_type spatial;
#include "waterline.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool rock = false;
varying vec3 world;
varying vec2 planar;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 axis = abs(mat3(MODEL_MATRIX) * NORMAL);
	planar = axis.y > max(axis.x, axis.z) ? world.xz : (axis.x > axis.z ? world.zy : world.xy);
}

void fragment() {
	clip_submerged(CAMERA_VISIBLE_LAYERS, world.y);
	vec3 tint = COLOR.rgb;
	if (rock) {
		float strata = texture(grain, planar * vec2(0.14, 0.27)).r;
		float detail = texture(grain, planar * 1.19).r;
		float wet = 1.0 - smoothstep(water_level - 0.06, water_level + 0.4, world.y + 0.2 * (strata - 0.5));
		float moss = smoothstep(0.59, 0.78, strata * 0.79 + detail * 0.21);
		tint = mix(tint, vec3(0.26, 0.32, 0.16), moss * 0.68);
		tint *= 0.53 + 0.46 * strata + 0.39 * detail - wet * 0.23;
		ROUGHNESS = 0.94 - wet * 0.58;
	} else {
		// Timber runs across the deck but along the side rails.
		vec2 planks = abs(world.y - 3.0) < 0.19 ? planar : planar.yx;
		float wood = texture(grain, planks * vec2(0.094, 1.8)).r;
		tint *= 0.73 + 0.44 * wood;
		ROUGHNESS = 0.9;
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
}
