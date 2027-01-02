shader_type spatial;

#include "waterline.gdshaderinc"
#include "relief.gdshaderinc"
uniform sampler2D sod : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D crag_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D shade_map : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec4 bounds;
uniform float route_length = 0.0;
#include "weather/ripples.gdshaderinc"
uniform float rain = 0.0;
uniform float wetness = 0.0;
uniform sampler2D roof_map : filter_linear, repeat_disable;
uniform vec2 roof_corner;
uniform float roof_span = 0.;
uniform bool distant_grass = false;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 northern_borders;
varying vec3 pos;
varying float ash;

void vertex() {
	pos = VERTEX;
	// Match Day.weather at each grid row. Vertex alpha stores cavity shading.
	vec2 distance_north = -pos.z - northern_borders;
	ash = route_length > 0.0 ? 0.5 * (smoothstep(-34.0, 34.0, distance_north.x)
			+ smoothstep(-40.0, 40.0, distance_north.y)) : 0.0;
}

float noise_at(vec2 p) {
	return texture(grain, p).r - 0.5;
}

// Stagger courses and vary the stone lengths without leaving cracks. Fade
// mortar below a pixel, keeping just the colour of the plaza at a distance.
vec3 paving(vec2 p, float grit, float stain, out float relief) {
	vec2 q = p * vec2(2.4, 3.65);
	float pixel = max(0.01, length(fwidth(q)));
	q += 0.09 * vec2(grit, stain);
	float row = floor(q.y);
	q.x = q.x * (0.95 + 0.15 * sin(row * 34.21)) + 0.5 * row;
	vec2 block = floor(q);
	float id = fract(dot(fract(block * vec2(0.231, 0.432)), fract(block.yx * 0.074) + 2.71));
	vec2 edge = abs(fract(q) - 0.5);
	float d = 0.15 - length(max(edge - vec2(0.36, 0.34), vec2(0.0)));
	float seam = smoothstep(-pixel * 0.42, 0.052 + pixel * 0.36, d);
	float bevel = smoothstep(0.012, 0.12 + pixel, d);
	relief = (seam * .53 + bevel * .41 + grit*.4 + .21 * id) * (1.-smoothstep(.19,.62,pixel));
	vec3 stone = mix(vec3(0.40, 0.37, 0.34), vec3(0.59, 0.545, 0.47), id);
	stone = mix(vec3(0.23, 0.22, 0.19), stone + 0.078 * (1.0 - bevel), seam);
	return mix(stone, vec3(0.465, 0.438, 0.402), smoothstep(0.23, 0.76, pixel)) +
			0.10 * grit + 0.14 * stain;
}

// Use a triplanar projection on rock so veins follow steep ridges without
// stretching. The broad strata run across several texture repeats.
vec3 cliffs(vec3 p, vec3 n, float drift, float patch) {
	vec3 w = n * n;
	w *= w;
	w /= dot(w, vec3(1.0));
	vec3 q = p * 0.077 + 0.14 * drift;
	q.y += 0.09 * patch;
	vec3 face = texture(crag_map, q.zy).rgb * w.x
			+ texture(crag_map, q.xz).rgb * w.y
			+ texture(crag_map, q.xy).rgb * w.z;
	float strata = noise_at(vec2(dot(p.xz, vec2(0.73, 0.58)), p.y * 3.8 + patch * 2.8) * 0.035);
	vec3 tint = mix(vec3(0.52, 0.59, 0.68), vec3(1.28, 1.19, 1.07),
			smoothstep(-0.49, 0.42, drift * 0.67 + 0.8 * patch + 0.9 * strata));
	return (face * 1.16 - 0.068) * tint;
}

void fragment() {
	clip_submerged(CAMERA_VISIBLE_LAYERS, pos.y);
	vec3 normal = normalize(NORMAL);
	vec3 n = mat3(INV_VIEW_MATRIX) * normal;
	vec2 p = pos.xz + pos.y * vec2(0.32, 0.71);
	float drift = noise_at(p * 0.0093);
	float patch = noise_at(p * 0.061);
	float fleck = noise_at(p * 0.49);
	float grit = noise_at(p * 1.91);
	float grove = UV2.x;
	float lush = clamp(0.25 + 0.76 * grove + drift + patch * 0.65, 0.0, 1.0);
	float dry = COLOR.r;
	float alpine = COLOR.b;
	float distance_fade = 1.0 - smoothstep(13.0, 53.0, -VERTEX.z);

	// Grassland under the moving blades. Two different scales break up the
	// patches in the undergrowth even with the grass setting disabled.
	vec2 verge = pos.xz + drift * vec2(0.53, 0.34);
	vec3 turf = texture(sod, verge * 0.41).rgb;
	vec3 field = mix(vec3(0.57, 0.57, 0.265), vec3(0.169, 0.31, 0.145), lush);
	vec3 heather = mix(vec3(0.66, 0.475, 0.216), vec3(0.35, 0.267, 0.185), lush);
	field = mix(field, heather, dry * 0.89);
	field = mix(field, vec3(0.305, 0.496, 0.177) + 0.29 * patch, COLOR.g * 0.48);
	field *= 0.42 + 1.32 * turf.g;
	field += 0.19 * patch + 0.087 * fleck + 0.085 * drift;
	// Beyond the cards, broad wind bands preserve the meadow colour.
	// Keep the same slope, planting, path and snow masks as the turf.
	if (distant_grass) {
		float band = smoothstep(33.,80.,length(VERTEX)) * (1.-smoothstep(140.,255.,length(VERTEX)));
		float gust = sin(dot(pos.xz,vec2(.37,.19)) - TIME*1.65 + .7*sin(pos.z*.51 - TIME*.81));
		float sprigs = texture(sod,verge * vec2(.15,.43) + vec2(.08*patch)).g - .47;
		field += vec3(.083,.103,.015) * band * (.23 + 1.86*sprigs + .18*gust);
	}
	float till = sin(pos.x * 8.98 + patch) * (1.0 - smoothstep(0.11, 0.37, fwidth(pos.x)));
	vec3 bed = vec3(0.36, 0.243, 0.121) + 0.052 * till + 0.14 * fleck;
	field = mix(field, bed, max(UV2.y, 0.0));

	vec3 rock = cliffs(pos, n, drift, patch);
	rock *= mix(vec3(1.0), vec3(1.29, 0.83, 0.62), dry);
	float slope = 1.0 - smoothstep(0.57, 0.89, n.y + 0.17 * patch + 0.12 * fleck);
	float cliff = max(slope, smoothstep(13.0, 26.0, pos.y + 4.1 * drift + patch * 3.0));
	vec3 ground = mix(field, rock, cliff);
	float snowline = route_length > 0.0 ? mix(47.0, 24.0, alpine) : 25.0;
	float depth = smoothstep(snowline, snowline + 8.5, pos.y + 11.0 * drift + patch * 4.5);
	float snow = depth * smoothstep(0.46, 0.855, n.y + drift * 0.46 + patch * 0.26 + rock.r * 0.21);
	vec3 ice = vec3(0.811, 0.861, 0.927) + patch * 0.108 + fleck * 0.062 + grit * 0.056;
	ground = mix(ground, ice, snow);

	// A worn pair of shallow wheel tracks with crumbling edges. The road
	// distance is continuous through junctions and country footpaths.
	vec3 dirt = texture(soil, pos.xz * 0.31 + vec2(patch * 0.063, drift * 0.12)).rgb;
	float grain_height = dot(dirt, vec3(0.28, 0.55, 0.17)) - 0.43;
	float lane = abs(UV.x) + 0.125 * patch + 0.17 * drift;
	float wheel = abs(lane - 0.92) + 0.095 * fleck + 0.05 * grain_height;
	float rut = 1.0 - smoothstep(0.064, 0.275, wheel);
	float lip = 1.0 - smoothstep(0.0, 0.095, abs(wheel - 0.24));
	vec3 earth = dirt * vec3(1.09, 1.15, 1.19) + 0.16 * fleck + 0.12 * drift + 0.14 * patch;
	earth *= 1.0 - 0.19 * grove - 0.242 * rut + 0.042 * lip;
	float ridge = (1.0 - smoothstep(0.0, 0.74, lane)) * smoothstep(-0.12, 0.32, patch + 0.47 * fleck + 0.2 * grit);
	earth = mix(earth, field, ridge * 0.69);
	earth = mix(earth, vec3(0.54, 0.474, 0.409) + 0.16 * patch + grain_height, cliff * 0.56);
	float frost = snow * clamp(0.68 - 0.54 * rut + 0.67 * patch + 0.49 * fleck, 0.0, 1.0);
	earth = mix(earth, ice, frost);
	earth *= mix(vec3(1.0), vec3(1.045, 0.81, 0.713), dry);
	float track = 1.0 - smoothstep(1.69, 2.54, lane + 0.84 * fleck + 0.45 * patch + 0.33 * grit + 0.29 * grain_height);
	if (route_length > 0.0) {
		track *= smoothstep(15.0, 22.0, min(-pos.z, route_length + pos.z) + patch);
	}
	ground = mix(ground, earth, track);
	float wet = 1.0 - smoothstep(water_level + 0.025, water_level + 0.28, pos.y + 0.082 * fleck);
	float bank = 1.0 - smoothstep(4.5, 6.7, UV.y + patch + fleck * 0.5);
	vec3 sand = mix(vec3(0.473, 0.417, 0.315) + 0.21 * fleck + grain_height, rock, 0.33);
	ground = mix(ground, sand, bank);
	ground *= 1.0 - bank * wet * 0.38;
	float relief = 0.0;
	if (UV2.y < 0.0) {
		ground = mix(ground, paving(pos.xz, grit, fleck, relief) + grain_height * 0.52,
				smoothstep(0.25, 0.7, -UV2.y + fleck * 0.2));
	}

	float height = mix(0.016 * turf.g, rock.r * 0.13, cliff * (1.0 - snow));
	height = mix(height, grain_height * 0.039 - rut * 0.029 + lip * 0.006, track);
	height = mix(height, 0.055 * ground.g, max(bank, -UV2.y));
	float puddle = 0.0;
	// Burnt fields and soot-dark cobbles keep their colour even when
	// seen across a border from another town. Valley has no climate mask.
	if (ash > 0.0) {
		vec3 soot = mix(vec3(.31,.22,.14), vec3(.25,.25,.23), ash);
		float wash = smoothstep(-.4,.28,patch + .48*drift + .16*grit);
		float earth_mask = 1. - max(track, smoothstep(.10,.62,-UV2.y));
		ground = mix(ground,soot + .17*grit + .15*patch,ash * earth_mask * (.55 + .4*wash));
		ground *= 1. - ash * (.083 + wash * .14);
		// Cart ruts, loose ash and dark pools settle in the joints.
		float paved = smoothstep(.18,.67,-UV2.y);
		float scuff = patch*.73 + .24*fleck + .12*grit + .17*drift;
		float mud = smoothstep(.037, .21, scuff + .12*rut + .055*wash);
		ground = mix(ground,soot+.1 + fleck*.18 + .16*grit, (ash*.59+.37)*paved*mud);
		ground *= 1.-paved*(rut*.21 + .26*(1.-smoothstep(-.33,-.26,scuff)));
		puddle = smoothstep(.19,.31,scuff+.092*rut-.051*relief)*ash*paved;
		ground *= 1.-.24*puddle;
		height += (.011*relief+.003*grit)*(1.-puddle)*paved;
	}
	// Water fills shallow depressions first, then joins into pools along
	// ruts and flagstones. The same world coordinates span streamed bands.
	float pool = 0.;
	float rings = 0.;
	float film = max(wetness, rain*.6) * (1.-snow) * smoothstep(.5,.91,n.y);
	if (film > .001) {
		// Share the streaks' roof heights. Water can wick under an eave,
		// but rain cannot land on flagstones under a covered passage.
		float open_sky = 1.;
		if (roof_span > 0. && length(VERTEX) < 11.5) {
			vec2 cell = (pos.xz - roof_corner) / roof_span;
			float cover = textureLod(roof_map, cell, 0.).r - pos.y;
			open_sky -= smoothstep(.63, 1.65, cover) * (1. - smoothstep(8., 11.5, length(VERTEX)));
			film *= mix(.13, 1., open_sky);
		}
		float low = noise_at(pos.xz * .19) + .29*fleck + .12*grit + .09*rut - .03*relief;
		float level_weight = smoothstep(.967,.997,n.y) * (1. - cliff) * (1. - bank);
		float paving_or_road = max(track,smoothstep(.15,.55,-UV2.y));
		float edge = .48 - .36*wetness + .07*(1.-paving_or_road);
		pool = level_weight * smoothstep(edge-.025,edge+.014,low) * smoothstep(.04,.46,wetness);
		pool *= mix(.5,1.,paving_or_road) * open_sky;
		float near_eye = 1. - smoothstep(7.,20.,length(VERTEX));
		if (near_eye > 0. && rain > 0.) {
			rings = rain * open_sky * near_eye * (raindrop(pos.xz * 1.77) + .67*raindrop(pos.zx * 2.45 + 6.1));
		}
		height = mix(height, .0006 * grit, pool) + .006 * rings * max(puddle,pool);
	}
	NORMAL = relief_normal(VERTEX, normal, height * distance_fade);
	// A baked, single-channel contact map anchors foundations, trees and
	// scree without a screen-space pass. Leave adjacent strip edges clear.
	vec2 local = pos.xz - bounds.xy;
	float end_fade = smoothstep(0.0, 3.35, min(local.y, bounds.w - local.y));
	float contact = texture(shade_map, local / bounds.zw).r;
	ground *= mix(1.0, max(0.52, contact), end_fade);
	ground = max(ground * COLOR.a, vec3(0.02));
	ground *= 1. - (.22 + .06*patch) * film;
	puddle = max(puddle, pool);
	float glint = pow(1. - clamp(dot(NORMAL, VIEW),0.,1.), 3.);
	vec3 reflection = vec3(.38,.51,.63) * (.68 + .32 * glint + .18*patch);
	ground = mix(ground * (1.-pool*.25), reflection, pool*(.29+.57*glint));
	ground += vec3(.24,.31,.36) * rings * (.11 + .89*puddle);
	// Merge subpixel highlights into the wet road as its texture minifies.
	float far_wet = smoothstep(9., 43., length(VERTEX)) * max(film, puddle);
	ground = max(ground, vec3(0.));
	ALBEDO = OUTPUT_IS_SRGB ? ground : pow(ground, vec3(2.2));
	ROUGHNESS = max(.21 + .37*far_wet, .966-.52*bank*wet-.12*snow-.73*puddle-.47*film);
	SPECULAR = (.33 + .23*film + .21*puddle) * (1. - .57*far_wet);
}
