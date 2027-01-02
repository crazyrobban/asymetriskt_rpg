shader_type spatial;
#include "relief.gdshaderinc"
#include "weather/bridge_film.gdshaderinc"

// Each building stays opaque. Vertex alpha selects the finish; only the
// lanterns, log ends and inset panes need UVs. Other faces use metres.
uniform sampler2D leaves : filter_linear_mipmap, repeat_enable;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform sampler2D oak : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D crag : repeat_enable, filter_linear_mipmap;
varying vec3 local_point;
varying vec3 local_face;

void vertex() {
	local_point = VERTEX;
	local_face = NORMAL;
}

float random_block(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx) * vec3(0.1031, 0.11369, 0.13787));
	v += dot(v, v.yxz + 31.32);
	return fract((v.x + v.y) * v.z);
}

// Interlocking courses of split stone and overlapping rounded shingles.
// Fade both the seam colour and the relief before the courses are subpixel.
vec4 courses(vec2 p, vec3 tint, float stain, float grit, bool roof) {
	vec2 q = p * (roof ? vec2(3.43, 4.76) : vec2(1.43, 2.92));
	float fw = max(length(fwidth(q)) * 0.48, 0.008);
	q += (roof ? 0.031 : 0.062) * grit;
	float row = floor(q.y);
	q.x *= roof ? 1.0 : 0.955 + 0.157 * sin(11.53 * row);
	q.x += row * 0.5;
	float block = random_block(floor(q)) - 0.5;
	vec2 f = fract(q);
	vec2 edge = 0.5 - abs(f - 0.5);
	float corner = roof ? 0.176 : 0.097;
	float d = corner - length(max(vec2(corner) - edge * vec2(1.31, 1.0), vec2(0.0)));
	float seam = smoothstep(0.015 - fw * 0.65, 0.049 + fw, d);
	float bevel = smoothstep(0.026, corner + fw, d);
	float foot = 1.0 - smoothstep(0.06, 0.37, f.y);
	float fall = roof ? 1.15 - f.y * 0.36 : 1.0 + (1.0 - bevel) * (0.18 - foot * 0.33);
	vec3 result = tint * (fall + 0.39 * block) * (0.44 + 0.56 * seam);
	float relief = (0.014 + (roof ? 0.018 * (1.0 - f.y) : 0.0)) * (0.58 * bevel + 0.42 * seam);
	if (roof) {
		float moss = smoothstep(0.142, 0.32, stain + 0.27 * grit + 0.082 * block);
		result = mix(result, vec3(0.248, 0.282, 0.128) + 0.17 * grit, moss * 0.55);
	}
	float fade = smoothstep(0.24, 0.81, fw);
	return mix(vec4(result, relief), vec4(tint, 0.0), fade);
}

// Lead strips, small variations in the glass and dark reveals around the frame.
vec3 glazing(vec2 uv, vec3 tint, float shine, float grit) {
	vec2 q = uv * vec2(5.4, 4.75);
	q = vec2(q.x + q.y, q.x - q.y);
	vec2 edge = 0.5 - abs(fract(q) - 0.5);
	float pixel = min(0.6, max(0.01, length(fwidth(q)) * 0.35));
	float lead = 1.0 - smoothstep(0.029 - pixel, 0.049 + pixel, min(edge.x, edge.y));
	float tone = random_block(floor(q));
	vec3 pane = tint * (0.83 + tone * 0.26 + 0.25 * grit);
	pane += vec3(0.207, 0.308, 0.389) * shine;
	pane = mix(pane, vec3(0.093, 0.102, 0.118), lead * (1.0 - smoothstep(0.21, 0.54, pixel)));
	return pane;
}

void fragment() {
	vec3 p = local_point;
	vec3 face = normalize(local_face);
	vec3 side = vec3(face.z, 0.0, -face.x);
	side = length(side) < 0.01 ? vec3(1.,0.,0.) : normalize(side);
	vec2 uv = vec2(dot(side, p), dot(cross(face, side), p));
	vec2 seed = fract(MODEL_MATRIX[3].xz * vec2(0.132, 0.277));
	float stain = texture(patina, uv * 0.188 + seed).r - 0.5;
	float grit = texture(patina, uv * 1.264).r - 0.5;
	float tag = COLOR.a;
	vec3 base = COLOR.rgb;
	vec3 glow = vec3(0.0);
	float relief = 0.0;
	float matte = 0.882;
	if (tag < 0.1) {
		float fringe = smoothstep(0.0, 0.2, min(UV.y, 1.0 - UV.y));
		float flicker = 0.94 + 0.046 * sin(TIME * 6.7 + seed.x * 17.0) + 0.025 * sin(TIME * 12.51);
		vec3 amber = mix(vec3(0.86, 0.312, 0.047), vec3(1.0, 0.858, 0.485), fringe);
		glow = amber * flicker * (0.65 + 0.38 * fringe);
		base = amber * 0.22;
	} else if (tag < 0.45) {
		bool roof = tag > 0.30;
		vec4 masonry = courses(uv, base, stain, grit, roof);
		float grain = texture(crag, uv * 0.47 + seed).g - 0.413;
		base = masonry.rgb * (0.972 + 0.31 * stain + 0.24 * grit + (roof ? 0.34 : 0.86) * grain);
		relief = masonry.a + grain * (roof ? 0.007 : 0.023);
	} else if (tag < 0.50) {
		// Straw follows the slope from the stake out to the skirt.
		float angle = atan(p.x, p.z + 0.00001) / TAU;
		vec2 bundles = vec2(p.y * 0.88, angle * 20.0 + 0.037 * stain);
		float blade = texture(oak, bundles).g;
		float straw = texture(oak, bundles * vec2(0.54, 2.0) + blade * 0.066).g;
		base *= 0.23 + blade * 0.96 + straw * 0.96 + 0.39 * stain;
		relief = (blade + straw) * 0.035;
	} else if (tag < 0.66) {
		vec2 grain_uv = tag < 0.61 && abs(face.y) < 0.67 ? uv.yx : uv;
		vec3 wood = texture(oak, grain_uv * vec2(0.47, 0.927) + seed).rgb;
		base *= vec3(0.344) + wood * vec3(1.52, 1.94, 2.41) + 0.16 * grit + 0.22 * stain;
		relief = wood.g * 0.026 + 0.006 * grit;
		if (tag < 0.58 && abs(face.y) < 0.67) {
			float q = grain_uv.y * 4.65;
			float pixel = min(fwidth(q) * 0.38, 0.44);
			q += (wood.r - 0.5) * 0.062;
			float joint = smoothstep(0.011 - pixel, 0.044 + pixel, 0.5 - abs(fract(q) - 0.5));
			float fade = 1.0 - smoothstep(0.17, 0.45, pixel);
			float plank = (0.32 + 0.68 * joint) * (0.84 + 0.27 * random_block(vec2(floor(q), 1.0)));
			base *= mix(0.91, plank, fade);
			relief += joint * fade * 0.011;
		}
	} else if (tag < 0.70) {
		// Saw marks and the bark rim around each split log.
		float r = length(UV + vec2(0.0, 0.052));
		float distance_to_center = length(UV + vec2(0.024, -0.035)) + 0.054 * grit;
		float rings = sin(distance_to_center * 97.0);
		float rim = smoothstep(0.78, 0.87, r + grit * 0.173);
		base = mix(base * (0.93 + 0.08 * rings + 0.39 * grit + 0.37 * stain), vec3(0.232, 0.138, 0.082), rim);
		relief = 0.002 * rings + 0.016 * rim;
	} else if (tag < 0.77) {
		// Darken old metal and keep small highlights along the fittings.
		base *= 0.97 + 0.51 * stain + 0.57 * grit;
		relief = 0.009 * grit;
		METALLIC = 0.58;
		matte = 0.398 + 0.12 * grit;
	} else if (tag < 0.89) {
		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		vec3 glass = glazing(uv, base, 0.168 + 0.82 * fresnel, grit);
		vec2 edge = min(UV, 1.0 - UV);
		glass *= 0.51 + 0.49 * smoothstep(0.0, 0.134, min(edge.x, edge.y));
		glass *= 0.8 + 0.16 * sin(PI * UV.y) + 0.047 * UV.x;
		glow = glass * (base.r > base.b ? 0.83 : 0.46);
		base = glass * 0.38;
		matte = 0.22;
	} else if (tag < 0.95) {
		// Blend shadows from small overlapping leaves into the hedge core.
		vec4 spray = texture(leaves, uv * 1.32 + seed);
		float foliage = spray.a * (spray.g - 0.34);
		base *= 0.83 + foliage * 1.27 + 0.67 * grit + 0.31 * stain;
		relief = foliage * 0.034 + 0.007 * grit;
		glow = base * 0.12;
	} else if (tag < 0.986) {
		// Fruit and onion skins have a waxy sheen. Use a fixed projection
		// to keep the speckles in place across smoothly rounded surfaces.
		vec2 peel = p.xy + p.z * vec2(-0.74, 0.68);
		float grain = texture(patina, peel * 4.17).r - 0.5;
		base *= 0.92 + 0.16 * grain + 0.14 * local_face.y;
		matte = 0.45 + 0.21 * grain;
		relief = 0.001 * grain;
	} else {
		// Limewash catches rain streaks below the eaves and damp near the sill.
		float wash = texture(patina, uv * vec2(0.78, 0.06) + seed).r;
		base *= 0.94 + 0.22 * stain + 0.19 * grit + 0.12 * wash;
		relief = 0.011 * grit;
	}
	base *= mix(0.603, 1.0, smoothstep(-0.15, 1.18, p.y + stain * 0.6));
	if (bridge_rain.y > 0.0 && tag > 0.1 && tag < 0.77) {
		vec3 position = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
		wet_surface(position, face.y, dot(NORMAL, VIEW), stain + grit, length(VERTEX), base, matte, relief);
	}
	float detail = 1.0 - smoothstep(13.0, 49.0, -VERTEX.z);
	NORMAL = relief_normal(VERTEX, NORMAL, relief * detail);
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(max(base, vec3(0.0)), vec3(2.2));
	// Lamp panes should recede with the masonry in haze.
	glow = max(glow, vec3(0.)) * (1. - .81 * smoothstep(24., 86., length(VERTEX)));
	EMISSION = OUTPUT_IS_SRGB ? glow : pow(glow, vec3(2.2));
	ROUGHNESS = matte;
}
