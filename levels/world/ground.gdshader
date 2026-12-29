shader_type spatial;

#include "waterline.gdshaderinc"
uniform float route_length = 0.0;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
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

void fragment() {
	vec3 normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	clip_submerged(CAMERA_VISIBLE_LAYERS, pos.y);
	NORMAL = faceforward(normal, VERTEX, normal);
	vec3 world_normal = mat3(INV_VIEW_MATRIX) * NORMAL;
	// Keep field and road masks continuous across triangles. For steep
	// slopes project the stone and snow noise onto the cliff faces as well.
	vec2 p = pos.xz + pos.y * vec2(0.32, 0.71);
	float drift = noise_at(p * 0.0093);
	float patch = noise_at(p * 0.067);
	float fleck = noise_at(p * 0.54);
	float grit = noise_at(p * 2.35);
	float grove = UV2.x;
	float lush = clamp(0.28 + 0.71 * grove + drift + patch * 0.55, 0.0, 1.0);
	vec3 grass = mix(vec3(0.59, 0.60, 0.27), vec3(0.21, 0.355, 0.182), lush);
	// Continuous masks on both sides of each pass. The valley scene has
	// no regional colours and shares the same terrain shader.
	vec2 region = route_length > 0.0 ? COLOR.rg : vec2(0.0);
	vec3 heather = mix(vec3(0.66, 0.50, 0.23), vec3(0.38, 0.30, 0.22), lush);
	grass = mix(grass, heather, region.x * 0.87);
	grass = mix(grass, vec3(0.36, 0.55, 0.22) + 0.28 * patch, region.y * 0.40);
	grass += 0.17 * patch + 0.135 * fleck + 0.14 * grit;
	float till = sin(pos.x * 8.98 + patch) * (1.0 - smoothstep(0.12, 0.38, fwidth(pos.x)));
	vec3 soil = vec3(0.39, 0.272, 0.14) + 0.052 * till + 0.13 * fleck;
	grass = mix(grass, soil, max(UV2.y, 0.0));
	vec3 weight = world_normal * world_normal;
	weight *= weight;
	weight /= dot(weight, vec3(1.0));
	float slope = dot(weight, vec3(noise_at(pos.zy * 0.069), patch, noise_at(pos.xy * 0.069)));
	float stone_grain = dot(weight, vec3(noise_at(pos.zy * 0.49), fleck, noise_at(pos.xy * 0.49)));
	float strata = noise_at(vec2(dot(pos.xz, vec2(0.77, 0.65)), pos.y * 3.8 + slope * 2.4) * 0.042);
	vec3 rock = mix(vec3(0.23, 0.235, 0.26), vec3(0.52, 0.48, 0.41),
			smoothstep(-0.45, 0.36, drift * 0.65 + 0.81 * slope + 0.76 * strata));
	rock += stone_grain * 0.155 + grit * 0.09;
	rock *= mix(vec3(1.0), vec3(1.17, 0.85, 0.71), region.x);
	float cliff = max(1.0 - smoothstep(0.56, 0.86, world_normal.y + 0.14 * patch),
			smoothstep(12.0, 23.0, pos.y + 3.0 * drift));
	vec3 ground = mix(grass, rock, cliff);
	float snowline = route_length > 0.0 ? mix(47.0, 24.0, COLOR.b) : 25.0;
	float dusting = smoothstep(snowline, snowline + 9.0, pos.y + 11.0 * drift + slope * 4.5);
	float snow = dusting * smoothstep(0.32, 0.79, world_normal.y + drift * 0.55 + slope * 0.38);
	vec3 ice = vec3(0.78, 0.826, 0.87) + slope * 0.11 + stone_grain * 0.12;
	ground = mix(ground, ice, snow);
	ground = mix(vec3(0.405, 0.355, 0.261) + fleck * 0.24, ground,
			smoothstep(4.5, 6.7, UV.y + patch + fleck * 0.5));

	float road = abs(UV.x + 0.27 * patch + 0.13 * drift);
	float rut = 1.0 - smoothstep(0.075, 0.37, abs(road - 0.92) + 0.20 * fleck);
	vec3 earth = mix(vec3(0.63, 0.488, 0.315), vec3(0.41, 0.306, 0.204),
			clamp(0.34 * grove + 0.66 * rut + 0.46 * patch, 0.0, 1.0));
	float ridge = (1.0 - smoothstep(0.0, 0.75, road)) * smoothstep(0.04, 0.33, patch + 0.22 * fleck);
	earth = mix(earth, grass, ridge * 0.65);
	earth = mix(earth, vec3(0.52, 0.51, 0.49) + 0.17 * patch, cliff * 0.72);
	earth = mix(earth, ice, snow * (0.48 - 0.38 * rut + 0.44 * patch));
	earth += 0.21 * fleck + 0.19 * grit + 0.09 * drift;
	earth *= mix(vec3(1.0), vec3(1.02, 0.82, 0.76), region.x);
	float track = 1.0 - smoothstep(1.65, 2.51, road + 0.8 * fleck + 0.55 * patch + 0.18 * grit);
	if (route_length > 0.0) {
		track *= smoothstep(15.0, 22.0, min(-pos.z, route_length + pos.z) + patch);
	}
	ground = mix(ground, earth, track);
	float relief = 0.;
	float wet = 0.;
	if (UV2.y < 0.0) {
		ground = mix(ground, paving(pos.xz, grit, fleck, relief),
				smoothstep(0.25, 0.7, -UV2.y + fleck * 0.2));
	}
	// Burnt fields and soot-dark cobbles keep their colour even when
	// seen across a border from another town. Valley has no climate mask.
	if (route_length > 0.0 && COLOR.a > 0.0) {
		float ash = COLOR.a;
		vec3 dirt = mix(vec3(.31,.22,.14), vec3(.25,.25,.23), ash);
		float wash = smoothstep(-.4,.28,patch + .48*drift + .16*grit);
		float earth_mask = 1. - max(track, smoothstep(.10,.62,-UV2.y));
		ground = mix(ground,dirt + .17*grit + .15*patch,ash * earth_mask * (.55 + .4*wash));
		ground *= 1. - ash * (.083 + wash * .14);
		// Cart ruts, loose ash and dark pools settle in the joints.
		float paved = smoothstep(.18,.67,-UV2.y);
		float scuff = patch*.73 + .24*fleck + .12*grit + .17*drift;
		float mud = smoothstep(.037, .21, scuff + .12*rut + .055*wash);
		ground = mix(ground,dirt+.1 + fleck*.18 + .16*grit, (ash*.59+.37)*paved*mud);
		ground *= 1.-paved*(rut*.21 + .26*(1.-smoothstep(-.33,-.26,scuff)));
		wet = smoothstep(.19,.31,scuff+.092*rut-.051*relief)*ash*paved;
		ground *= 1.-.24*wet;
		float bump = (.011*relief+.003*grit)*(1.-wet)*paved;
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 n = cross(dy,NORMAL);
		float area = dot(dx,n);
		vec3 gradient = (n*dFdx(bump) + cross(NORMAL,dx)*dFdy(bump))*sign(area)/max(abs(area),1.e-10);
		NORMAL = normalize(NORMAL - clamp(gradient, vec3(-.25),vec3(.25)));
	}
	ALBEDO = OUTPUT_IS_SRGB ? ground : pow(max(ground, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.96 - wet*.73;
}
