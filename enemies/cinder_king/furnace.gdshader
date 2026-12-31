shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://levels/world/relief.gdshaderinc"

// Grain is baked in bind space. Finish (UV2) carries metalness, roughness
// and, on its last row, the emissive region of the skinned mesh.
// The face shares this draw. Values above .91 in Finish.x identify the material.
// .912 trophy bone, .920 horn, .930–.942 enamel, .951 saliva,
// .957–.960 oral tissue, .990 hide. On the emissive row .938 is
// the throat and .969–.995 are the three pairs of eyes.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
// Linear data in bind UVs. R is relief, G is pigment, B is exposed ember.
uniform sampler2D basalt : repeat_enable, filter_linear_mipmap;
uniform float charge : hint_range(0.0, 1.0);
uniform float fury : hint_range(0.0, 1.0);
uniform float hurt : hint_range(0.0, 1.0);
uniform vec3 contact;
uniform vec2 fixation;
uniform float ash : hint_range(0.0, 1.0);
uniform float awake = 1.0;
uniform float summon = 0.0;
varying vec3 pose;

void vertex() {
	pose = VERTEX;
}

// All six corneas have a circular UV projection. The recessed rims occlude
// the iris from the sides. Fade the fibres into a steady glow at distance.
vec3 iris(vec2 point, float heat, float main_pair) {
	float radius = length(point);
	float px = max(fwidth(radius), 0.001);
	vec2 direction = point / max(radius, 0.001);
	float stream = texture(grain, direction * 0.41 + radius * 0.084).r;
	float fibre = texture(grain, direction * 1.86 + radius * 0.24 + stream * 0.086).r;
	float flicker = texture(grain, point * 0.15 + vec2(0.0, TIME * 0.037)).r;
	float veins = smoothstep(0.33, 0.80, fibre * 0.72 + stream * 0.47);
	// A coal-black perimeter, a broken outer ring, then radial gold fibres.
	float distance_from_rim = 1.0 - radius + 0.21 * (flicker - 0.5) + 0.17 * (stream - 0.54);
	float inside = smoothstep(-0.15 - px, 0.13 + px, distance_from_rim);
	vec3 ember = vec3(0.63, 0.031, 0.003) * (0.32 + veins * 0.8)
			* (1.0 - smoothstep(1.0, 2.82, radius));
	vec3 lava = mix(vec3(0.9, 0.053, 0.002), vec3(1.44, 0.90, 0.23), veins * veins);
	float rim = abs(distance_from_rim - 0.059);
	lava += vec3(0.76, 0.27, 0.024) * (1.0 - smoothstep(0.0, 0.052 + px, rim));
	vec3 fire = mix(ember, lava, inside);
	// The horizontal slit width shrinks as he winds up a strike.
	float opening = 0.31 - 0.092 * heat + 0.014 * sin(TIME * 3.2);
	float slit = abs(point.x) + 0.31 * pow(abs(point.y), 1.65) - opening;
	float pupil = smoothstep(-0.7 * px, 0.7 * px, slit);
	fire += vec3(1.27, 0.65, 0.12) * (1.0 - smoothstep(0.0, 0.16, slit)) * inside;
	fire *= pupil * smoothstep(-1.22, -0.28, point.y);
	fire *= mix(vec3(0.94, 0.45, 0.28), vec3(1.0), main_pair);
	float catchlight = 1.0 - smoothstep(0.038, 0.127, length(point + vec2(0.22, 0.29)));
	catchlight += 0.68 * (1.0 - smoothstep(0.015, 0.068, length(point + vec2(0.39, 0.24))));
	fire += vec3(1.18, 1.06, 0.88) * catchlight;
	float focus = 1.0 - smoothstep(0.12, 0.92, px);
	return mix(vec3(1.11, 0.25, 0.009), fire, focus) * mix(0.67, 1.0, main_pair);
}

// Turbulent coals inside the open jaws. Travel up the throat in local
// coordinates so the warm core stays anchored when the head turns.
vec3 breath(vec2 point, float heat) {
	vec2 scroll = vec2(0.0, TIME * 0.21);
	float billow = texture(grain, point * 0.25 + scroll).r;
	float flame = texture(grain, point * 0.73 + 0.24 * billow + scroll * 1.6).r;
	float spark = texture(grain, point * 2.6 + scroll * 3.1).r;
	float falloff = length(point * vec2(1.0, 0.78));
	float depth = 1.0 - falloff + billow * 0.86 + flame * 0.81 + spark * 0.34 - 1.10;
	vec3 red = vec3(1.19, 0.052, 0.002) * smoothstep(-0.22, 0.46, depth);
	vec3 gold = vec3(1.24, 0.61, 0.057) * smoothstep(0.29, 0.89, depth);
	// Roll off the flame at the edge of the opening. The folds around
	// it pick up a dim reflection of the flame instead of a bright ring.
	float edge = falloff + 0.21 * (spark - 0.5) + 0.13 * (billow - 0.5);
	float bank = 1.0 - smoothstep(0.28, 0.96, edge);
	vec3 bounce = vec3(0.063, 0.003, 0.002) * (0.32 + flame) * (1.0 - smoothstep(0.3, 1.22, edge));
	return ((red + gold) * bank + bounce) * (0.63 + heat * 1.62);
}

void fragment() {
	float soot = texture(grain, UV * 2.8).r;
	float grit = texture(grain, UV * 9.1 + 0.41).r;
	float pitting = texture(grain, UV * 24.0).r;
	vec3 ink = COLOR.rgb * (0.49 + 0.61 * soot + 0.34 * grit + 0.07 * pitting);
	float metal = UV2.x > 0.91 ? 0.035 : UV2.x;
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
	float exposed = 0.0;
	float transmission = 0.0;
	float occlusion = 1.0;
	float height = (0.004 * grit + 0.0016 * pitting - 0.004 * seam) * (1.0 - metal * 0.8);
	height *= 1.0 - enamel * 0.88;
	// Use a finer grain on the lips and let the teeth catch a longer highlight.
	if (UV2.x > 0.91 && UV2.y < 0.91) {
		seam = 0.0;
		height *= 0.43;
		rough = clamp(UV2.y + (grit - 0.5) * 0.19, 0.18, 0.76);
		if (UV2.x < 0.915) {
			// Dry, pitted bone on the skull beside his cheek.
			float stain = texture(grain, UV * 5.3).r;
			float pits = 1.0 - smoothstep(0.12, 0.32, pitting);
			float fault = abs(stain + grit * 0.11 - 0.42);
			float edge = 0.037 + fwidth(fault);
			float split = (1.0 - smoothstep(0.0, edge, fault)) * 0.037 / edge;
			height = 0.00087 * (grit - pits - split) + 0.0018 * (stain - 0.5);
			ink *= (0.27 + 0.73 * stain + 0.22 * grit) * (1.0 - 0.48 * split - 0.31 * pits);
			occlusion = 1.0 - 0.96 * smoothstep(0.71, 0.81, UV2.y);
		} else if (UV2.x < 0.925) {
			float layer = texture(grain, UV * vec2(0.33, 1.89)).r;
			float fibre = texture(grain, UV * vec2(1.34, 0.17) + 0.04 * layer).r;
			float gouge = abs(fibre - 0.38);
			float size = 0.062 + fwidth(gouge);
			float crack = (1.0 - smoothstep(0.0, size, gouge)) * 0.062 / size;
			float bands = fract(UV.y * 45.0 + layer * 0.36 + fibre * 0.12);
			float ridge = smoothstep(0.14, 0.39, bands) * (1.0 - smoothstep(0.45, 0.71, bands));
			ridge *= 1.0 - smoothstep(0.006, 0.03, fwidth(UV.y));
			height = (layer + fibre - 0.93) * 0.0045 + 0.0025 * ridge + 0.0019 * pitting;
			height -= 0.0024 * crack;
			ink *= (0.36 + 0.42 * fibre + 0.61 * layer + 0.45 * ridge) * (1.0 - 0.45 * crack);
			rough = clamp(0.65 - 0.21 * fibre - 0.14 * ridge, 0.33, 0.77);
		} else if (UV2.x < 0.945) {
			transmission = smoothstep(0.930, 0.942, UV2.x) * 0.56;
			float streak = texture(grain, UV * vec2(1.76, 0.12)).r;
			float band = texture(grain, UV * vec2(0.24, 1.7) + streak * 0.09).r;
			float cut = 1.0 - smoothstep(0.22, 0.32, streak + 0.08 * band);
			float root = 1.0 - smoothstep(0.06, 0.49, UV.y + 0.21 * (streak - 0.48));
			height = (streak - 0.47) * 0.0014 + (band - 0.4) * 0.00042 - cut * 0.00075;
			ink *= mix(vec3(1.02, 0.96, 0.86), vec3(0.76, 0.57, 0.39), root);
			ink *= (0.61 + 0.45 * streak + 0.31 * band) * (1.0 - 0.47 * cut);
			rough = clamp(0.17 + 0.16 * streak + 0.16 * root, 0.17, 0.5);
		} else if (UV2.x < 0.956) {
			height = 0.0;
			rough = 0.16;
			ink = vec3(0.061, 0.017, 0.019);
		} else if (UV2.x > 0.975) {
			vec3 rock = texture(basalt, UV).rgb;
			height = (rock.r - 0.5) * 0.014 + (pitting - 0.5) * 0.0007;
			float tint = smoothstep(0.06, 0.83, rock.g);
			ink *= mix(vec3(0.21, 0.25, 0.35), vec3(1.58, 1.31, 1.19), tint);
			rough = clamp(rough + 0.37 * (0.53 - rock.r) - 0.045 * tint, 0.32, 0.79);
			exposed = rock.b * awake * (0.225 + 0.32 * pulse + 1.47 * fever);
		} else {
			// Deep in the nostrils and recesses of the throat the glossy
			// film gives way to dark tissue occluded from direct light.
			transmission = (1.0 - smoothstep(0.957, 0.960, UV2.x)) * (0.52 + 0.64 * grit);
			// Heat just reaches the nostrils at the peak of the roar.
			float recess = smoothstep(0.59, 0.76, UV2.y);
			transmission += recess * fever * (0.18 + 0.22 * soot);
			occlusion = 1.0 - 0.96 * smoothstep(0.47, 0.77, UV2.y);
			rough = mix(0.94, rough, occlusion);
			height *= 0.52 * occlusion;
		}
		if (UV2.x > 0.956) {
			// Reflected fire follows the slant of the primary orbits.
			vec2 orbit = vec2(abs(UV.x - 0.5) - 0.1114, UV.y - 0.4635);
			orbit.y += orbit.x * 0.487;
			orbit *= vec2(12.1, 23.2);
			float halo = max(0.0, 1.49 - dot(orbit, orbit));
			exposed += 0.095 * halo * halo * smoothstep(0.02, 0.30, awake) * (1.0 + fever);
		}
	}
	NORMAL = relief_normal(VERTEX, NORMAL, height * (1.0 - step(0.95, UV2.y)));
	ink *= 1.0 - 0.8 * seam;
	light = vec3(1.0, 0.125, 0.006) * seam * (0.08 + fury * (1.46 + pulse));
	light += vec3(1.0, 0.116, 0.008) * exposed;
	// Transmitted light on tooth edges, tongue and palate is baked in
	// bind space. It moves with the jaw without a second moving light.
	float flare = smoothstep(0.25, 1.0, awake) * (0.25 + 1.45 * fever);
	light += vec3(1.0, 0.099, 0.011) * transmission * flare * (0.59 + 0.44 * pulse);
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
			ink = 0.002 * ink;
			float stare = smoothstep(0.01, 0.31, awake);
			float main_pair = smoothstep(0.969, 0.995, UV2.x);
			vec2 gaze = UV - fixation * mix(0.47, 1.0, main_pair);
			light = iris(gaze, fever, main_pair) * (0.027 + stare * (1.26 + fever * 0.5));
			rough = 0.26;
		} else if (UV2.x > 0.915) {
			ink = vec3(0.009, 0.001, 0.003);
			light = breath(UV, fever) * smoothstep(0.25, 1.0, awake);
			rough = 0.74;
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
	if (UV2.x > 0.945 && UV2.x < 0.956 && UV2.y < 0.91) {
		float drop = smoothstep(0.71, 1.0, sin(UV.y * 19.0 + UV.x * 0.46 - TIME * 1.67));
		vec3 glint = mix(vec3(0.58, 0.67, 0.76), vec3(1.0, 0.42, 0.23), fever);
		light += glint * (0.25 + rim * 0.43 + 0.57 * drop) * awake;
	}
	light += vec3(1.0, 0.155, 0.022) * rim * occlusion * (0.03 + 0.09 * awake + 0.22 * fever);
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
	SPECULAR = 0.5 * occlusion;
	ROUGHNESS = rough;
	METALLIC = metal;
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(ink, vec3(0.0)), vec3(0.55)) : ink;
	EMISSION = light;
}
