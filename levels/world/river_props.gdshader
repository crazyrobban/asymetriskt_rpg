shader_type spatial;
#include "waterline.gdshaderinc"
#include "relief.gdshaderinc"
#include "weather/bridge_film.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D timber : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D crag_map : repeat_enable, filter_linear_mipmap;
uniform bool rock = false;
varying vec3 world;
varying vec3 axis;
varying float height;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	axis = normalize(mat3(MODEL_MATRIX) * NORMAL);
	height = VERTEX.y;
}

void fragment() {
	clip_submerged(CAMERA_VISIBLE_LAYERS, world.y);
	vec3 tint = COLOR.rgb;
	float relief = 0.0;
	float damp = 1.0 - smoothstep(water_level - 0.05, water_level + 0.32, world.y);
	if (rock) {
		// Project the same geology as the cliffs at a finer scale. Wrap
		// the texture continuously over each ledge and over its cap.
		vec3 slope = normalize(axis);
		vec3 weight = slope * slope;
		weight *= weight;
		weight /= dot(weight, vec3(1.0));
		vec3 q = world * 0.37;
		vec3 strata = texture(crag_map, q.zy).rgb * weight.x
				+ texture(crag_map, q.xz).rgb * weight.y
				+ texture(crag_map, q.xy).rgb * weight.z;
		vec2 layer = world.xz + world.y * vec2(-0.43, 0.93);
		float rough = texture(grain, layer * 0.29).r;
		float fleck = texture(grain, layer * 1.67).r;
		float moss = smoothstep(0.536, 0.744, rough + 0.23 * (fleck - 0.5) + 0.087 * axis.y);
		float snow = smoothstep(23.0, 32.0, world.y) *
				smoothstep(0.37, 0.68, slope.y + 0.81 * (rough - 0.5) + 0.52 * (fleck - 0.5));
		tint *= max(vec3(0.28), strata * 2.24 - 0.11);
		tint = mix(tint, vec3(0.25, 0.288, 0.124) * (0.32 + fleck * 1.4), moss * 0.68 * (1.0 - smoothstep(13.0, 23.0, world.y)));
		tint = mix(tint, vec3(0.784, 0.836, 0.905) + (fleck - 0.5) * 0.16, snow);
		tint *= mix(0.57, 1.0, smoothstep(-0.17, 0.51, height)) * (1.0 - 0.29 * damp);
		relief = (strata.r * 0.048 + fleck * 0.015) * (1.0 - snow * 0.77) + snow * 0.035;
		ROUGHNESS = 0.93 - damp * 0.64;
	} else {
		// Encode orientation once per plank. Vertical posts carry uninterrupted
		// grain through the handrails even where their heights overlap.
		vec3 f = abs(axis);
		vec2 p = f.y > max(f.x, f.z) ? world.xz : (f.x > f.z ? world.zy : world.xy);
		bool deck = COLOR.a < 0.55;
		bool upright = COLOR.a < 0.62 && !deck;
		if (upright || (f.y > 0.9 && !deck)) {
			p = p.yx;
		}
		vec2 local = world.xz - MODEL_MATRIX[3].xz;
		float board = (local.y + 7.0) / 0.35;
		float shift = deck ? floor(board) : dot(COLOR.rgb, vec3(41.0, 3.0, 11.0));
		vec2 uv = p * vec2(0.39, 0.96) + fract(shift * vec2(0.371, 0.781));
		vec3 wood = texture(timber, uv).rgb;
		float stain = texture(grain, p * vec2(0.28, 0.93)).r;
		tint *= 0.19 + wood * vec3(1.37, 1.53, 1.71) + 0.26 * stain;
		tint *= 1.0 - 0.41 * damp;
		relief = wood.r * 0.022;
		ROUGHNESS = 0.91 - 0.39 * damp;
		if (deck && axis.y > 0.9) {
			float side = abs(local.x);
			float fw = clamp(fwidth(board) * 0.42, 0.008, 0.48);
			float level_part = smoothstep(0.042 - fw, 0.086 + fw, 0.5 - abs(fract(board) - 0.5));
			float wear = smoothstep(0.39, 0.76, 1.0 - abs(side - 0.82) + stain - 0.63);
			float bevel = mix(0.91, level_part, 1.0 - smoothstep(0.15, 0.44, fw));
			float shade = 1.0 - 0.34 * smoothstep(1.52, 2.26, side);
			tint *= (0.53 + bevel * 0.47) * shade * (1.0 + 0.18 * wear);
			relief += 0.013 * bevel;
			// Two lines of recessed iron pins over the supporting baulks.
			float d = length(vec2(side - 1.83, (fract(board) - 0.5) * 0.35));
			float pin = (1.0 - smoothstep(0.017 - fw * 0.25, 0.026 + fw * 0.25, d))
					* (1.0 - smoothstep(0.085, 0.19, fw));
			tint = mix(tint, vec3(0.164, 0.146, 0.135), pin);
			ROUGHNESS -= 0.22 * wear + 0.33 * pin;
			relief -= 0.012 * pin;
		}
		if (bridge_rain.y > 0.0) {
			wet_surface(world, axis.y, dot(NORMAL, VIEW), wood.r + stain - 0.8, length(VERTEX), tint, ROUGHNESS, relief);
		}
	}
	NORMAL = relief_normal(VERTEX, NORMAL, relief * (1.0 - smoothstep(11.0, 48.0, -VERTEX.z)));
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
}
