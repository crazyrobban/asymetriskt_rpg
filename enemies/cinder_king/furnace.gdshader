shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://levels/world/relief.gdshaderinc"

// Grain is baked in bind space. Finish (UV2) carries metalness, roughness
// and, on its last row, the emissive region of the skinned mesh.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float charge : hint_range(0.0, 1.0);
uniform float fury : hint_range(0.0, 1.0);
uniform float hurt : hint_range(0.0, 1.0);
uniform vec3 contact;
uniform float ash : hint_range(0.0, 1.0);
uniform float awake = 1.0;
uniform float summon = 0.0;
varying vec3 pose;

void vertex() {
	pose = VERTEX;
}

// Grain is a corneal projection on the two primary eyes. Resolve a dark
// slit at arm's length and keep the eye luminous beyond the blade's reach.
vec3 iris(vec2 point, float heat) {
	float radius = length(point);
	float px = max(fwidth(radius), 0.001);
	float focus = 1.0 - smoothstep(0.13, 0.9, px);
	vec2 direction = point / max(radius, 0.001);
	float fibre = texture(grain, direction * 0.7 + radius * 0.14).r;
	float curve = abs(point.x) + 0.43 * point.y * point.y;
	float aperture = 0.438 - heat * 0.095;
	float pupil = smoothstep(aperture - px * 0.52, aperture + px * 0.52, curve);
	vec3 gold = mix(vec3(1.0, 0.044, 0.002), vec3(1.0, 0.72, 0.085),
			smoothstep(0.32, 0.78, fibre + 0.147 * radius));
	float glint = 1.0 - smoothstep(0.04, 0.153, length(point + vec2(0.23, 0.41)));
	vec3 fire = gold * (0.85 + 0.57 * fibre) * pupil + glint * vec3(0.65, 0.57, 0.29);
	float edge = smoothstep(0.86, 1.39, radius);
	return mix(vec3(1.0, 0.232, 0.006), fire, focus * (1.0 - edge));
}

void fragment() {
	float soot = texture(grain, UV * 2.8).r;
	float grit = texture(grain, UV * 9.1 + 0.41).r;
	float pitting = texture(grain, UV * 24.0).r;
	vec3 ink = COLOR.rgb * (0.49 + 0.61 * soot + 0.34 * grit + 0.07 * pitting);
	float metal = min(UV2.x, 0.9);
	float rough = clamp(UV2.y + (grit - 0.42) * 0.4, 0.2, 0.92);
	vec3 light = vec3(0.0);
	float fever = 0.45 * fury + 0.55 * charge;
	float pulse = 0.5 + 0.5 * sin(TIME * 4.1 + 7.0 * soot);
	// Shallow pitting in the forged plates and deeper, cooling fissures
	// in the skin. A second pulse of heat opens the cracks at half health.
	float dist = abs(soot + (grit - 0.5) * 0.31 - 0.54);
	float width = max(fwidth(dist), 0.004);
	float enamel = smoothstep(0.1, 0.42, COLOR.g);
	float skin = (1.0 - smoothstep(0.08, 0.24, metal)) * (1.0 - step(0.91, UV2.y)) * (1.0 - enamel);
	float cleft = (1.0 - smoothstep(0.002, 0.017 + width, dist)) * 0.018 / (0.018 + width);
	float seam = cleft * skin * smoothstep(0.32, 0.68, grit);
	float height = (0.004 * grit + 0.0016 * pitting - 0.004 * seam) * (1.0 - metal * 0.8);
	height *= 1.0 - enamel * 0.88;
	NORMAL = relief_normal(VERTEX, NORMAL, height * (1.0 - step(0.95, UV2.y)));
	ink *= 1.0 - 0.8 * seam;
	light = vec3(1.0, 0.125, 0.006) * seam * (0.08 + fury * (1.46 + pulse));
	if (UV2.y > 0.95) {
		metal = 0.0;
		rough = 0.32;
		float glow = 1.3 + pulse * 0.4 + fever * 3.5;
		if (UV2.x > 0.8) {
			glow += 2.8;
		} else if (UV2.x > 0.54) {
			glow *= 0.45 + charge * 1.7;
		}
		light = ink * glow * mix(0.027, 1.0, smoothstep(0.29, 0.99, awake));
		if (UV2.x > 0.96) {
			ink = 0.03 * ink;
			float stare = smoothstep(0.01, 0.31, awake);
			light = iris(UV - vec2(0.0, 1.0), fever) * (0.027 + stare * (1.26 + fever * 0.5));
			rough = 0.62;
		}
		if (UV2.x > 0.695 && UV2.x < 0.795) {
			// Fire climbs from the buried tip, then runs the other way
			// when he charges a swing. Blade.rune encodes the distance.
			float rune = (UV2.x - 0.70) / 0.09;
			float line = 1.12 - 1.24 * summon;
			float kindle = smoothstep(line - 0.12, line + 0.02, rune) * (1.0 - awake);
			light += ink * (0.25 + 2.4 * kindle);
			float flash = 1.0 - smoothstep(0.0, 0.18, abs(rune - charge));
			light += vec3(1.0, 0.55, 0.14) * flash * charge;
		}
	}
	ink *= mix(vec3(0.22, 0.26, 0.36), vec3(1.0), awake);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	light += vec3(1.0, 0.155, 0.022) * rim * (0.03 + 0.09 * awake + 0.22 * fever);
	if (hurt > 0.0) {
		// The impact flashes through nearby scales and sends a small
		// wave of heat through the cracks around the contact point.
		float radius = length(pose - contact);
		float warmth = 1.0 - smoothstep(0.06, 0.58, radius + 0.12 * (soot - 0.5));
		float wave = 1.0 - smoothstep(0.0, 0.16, abs(radius - (0.76 - hurt * 0.58)));
		light += vec3(1.45, 0.32, 0.06) * hurt * (warmth * (0.59 + rim) + 0.089 * rim);
		light += vec3(1.43, 0.17, 0.016) * wave * hurt * (0.06 + seam * 2.8);
	}
	if (ash > 0.0) {
		// The fire consumes the far wing bones and the blade first,
		// then contracts around the face as the king's knees give way.
		vec3 center = mix(vec3(0.0, 0.84, -0.22), vec3(-0.25, 0.51, -0.51),
				smoothstep(0.46, 0.92, ash));
		float radius = length(pose - center);
		float gust = 0.26 * (soot - 0.5) + 0.19 * (grit - 0.5);
		float burn = 0.90 - min(0.77, radius * 0.84) + gust - ash;
		if (burn < 0.0) {
			discard;
		}
		float edge = 1.0 - smoothstep(0.0, 0.13, burn);
		light += vec3(2.5, 0.21, 0.005) * edge + vec3(2.1, 1.19, 0.16) * pow(edge, 5.0);
	}
	ROUGHNESS = rough;
	METALLIC = metal;
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(ink, vec3(0.0)), vec3(0.55)) : ink;
	EMISSION = light;
}
