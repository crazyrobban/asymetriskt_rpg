shader_type spatial;
render_mode world_vertex_coords, specular_disabled, cull_disabled;
#include "res://levels/world/wind.gdshaderinc"
#include "res://levels/world/brush.gdshaderinc"

uniform sampler2D foliage : filter_linear_mipmap, repeat_disable;
uniform bool bloom;
uniform bool bracken;
uniform bool shrub;
uniform sampler2D bark : filter_linear_mipmap, repeat_enable;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float scale = length(MODEL_MATRIX[1].xyz);
	float height = max(0.0, VERTEX.y - base.y);
	float flex = smoothstep(1.8, 9.0, height / scale);
	float phase = dot(base.xz, vec2(2.31, 4.77));
	vec2 wind = wind_at(base.xz, phase, TIME);
	if (COLOR.a > 0.08 && COLOR.a < 0.45) {
		// Blossom and birch. Lift a petal or leaf away from its own tree. Shrink
		// near the ground so the return to the canopy is invisible.
		float id = phase + 155.3 * COLOR.a;
		float age = fract(id + TIME * (0.157 + 0.041 * sin(id)));
		float roll = TIME * 3.3 + id;
		vec3 petal = VERTEX - base;
		petal.yz = mat2(vec2(cos(roll), sin(roll)), vec2(-sin(roll), cos(roll))) * petal.yz;
		VERTEX = base + petal * smoothstep(0.0, 0.08, min(age, 1.0 - age));
		VERTEX.xz += scale * vec2(sin(id), cos(id)) * (2.12 + 0.95 * cos(id * 1.32));
		VERTEX.xz += age * (vec2(3.1, 1.57) + wind) + 0.48 * vec2(cos(roll), sin(roll * 0.7));
		VERTEX.y += scale * ((bloom ? 4.38 : 6.46) + sin(id * 0.61)) * (1.0 - age) + 0.09 * sin(roll);
		COLOR.a = 1.0;
	}
	// The root and collision trunk stay planted. Branches lag the tips.
	vec2 branch = VERTEX.xz - base.xz;
	float flutter = sin(phase + dot(branch, vec2(1.2, 1.7)) + TIME * 2.7);
	if (bracken || shrub) {
		VERTEX += part_foliage(base, mix(base,VERTEX,.81), .92, height, shrub ? .74 : .87);
	}
	VERTEX.xz += height * flex * wind * 0.055;
	VERTEX.y += length(branch) * flex * flutter * 0.045;
	if (COLOR.a > 0.7 && COLOR.a < 0.9) {
		// Shape the lighting around the crown instead of the two faces of a fan.
		vec3 spread = vec3(branch.x, 0.6 + 0.21 * height, branch.y);
		NORMAL = normalize(normalize(spread) + 0.21 * NORMAL);
		float edge = 1.0 - UV.y;
		float weight = smoothstep(0.0, 0.8, edge);
		VERTEX.xz += (wind * 0.043 + 0.019 * flutter) * weight * min(1.0, height);
		COLOR.rgb *= (0.69 + 0.38 * edge + 0.12 * smoothstep(0.0, 7.0, height));
		if (bracken) {
			VERTEX.xz += height * (wind * 0.096 + branch * 0.062 * flutter);
			VERTEX.y -= (height + 0.19) * smoothstep(25.0, 43.0, distance(CAMERA_POSITION_WORLD, base));
		}
	} else if (COLOR.a < 0.05) {
		COLOR.rgb *= mix(0.38, 1.0, smoothstep(-0.15, 1.42, height));
	}
	COLOR.rgb *= 1.0 + (0.045 + COLOR.a * 0.06) * sin(phase);
}

void fragment() {
	vec3 tint = COLOR.rgb;
	float coverage = 1.0;
	if (COLOR.a > 0.7 && COLOR.a < 0.9) {
		vec4 spray = texture(foliage, UV);
		coverage = spray.a;
		float luma = dot(spray.rgb, vec3(0.33, 0.54, 0.13));
		// The same oak spray takes a green, copper or scarlet autumn tint.
		tint *= bloom ? vec3(0.21) + spray.rgb * vec3(1.01, 0.92, 0.82)
				: mix(vec3(luma), spray.rgb, 0.54) * vec3(1.37, 1.32, 1.49);
		// Thin leaves transmit skylight on both faces.
		NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
		EMISSION = tint * (OUTPUT_IS_SRGB ? 0.095 : 0.018);
	} else if (COLOR.a < 0.05) {
		vec3 wood = texture(bark, UV).rgb;
		tint *= vec3(0.43) + wood * vec3(1.32, 1.52, 1.89);
		NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	}
	ALPHA = coverage;
	ALPHA_SCISSOR_THRESHOLD = 0.48;
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(max(tint, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.95;
}
