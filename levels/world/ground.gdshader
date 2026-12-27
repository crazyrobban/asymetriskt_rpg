shader_type spatial;

#include "waterline.gdshaderinc"
uniform float route_length = 0.0;
varying vec3 pos;

float grain(vec2 p) {
	vec3 v = fract(p.xyx * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void vertex() {
	pos = VERTEX;
}

void fragment() {
	vec3 normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	clip_submerged(CAMERA_VISIBLE_LAYERS, pos.y);
	NORMAL = faceforward(normal, VERTEX, normal);
	vec3 world_normal = mat3(INV_VIEW_MATRIX) * NORMAL;
	float speck = grain(floor(pos.xz * 19.0));
	float variation = sin(pos.x * 0.62 + pos.z * 0.37) * sin(pos.z * 0.58);
	vec3 grass = mix(vec3(0.55,0.64,0.26), vec3(0.27,0.43,0.19), UV2.x);
	grass += 0.034 * variation + 0.024 * sin(pos.x + pos.z * 0.17);
	vec3 soil = mix(vec3(0.41,0.275,0.145), vec3(0.63,0.455,0.235), smoothstep(-0.2, 0.5, sin(pos.x*8.98)));
	grass = mix(grass, soil, UV2.y);
	vec3 rock = mix(vec3(0.33,0.36,0.39),vec3(0.53,0.51,0.47), 0.6 + 0.25 * variation);
	float cliff = max(1.0 - smoothstep(0.60,0.89,world_normal.y), smoothstep(11.0,23.0,pos.y));
	vec3 ground = mix(grass,rock,cliff);
	ground = mix(ground,vec3(0.79,0.85,0.90), smoothstep(30.0,38.0,pos.y + 6.0 * world_normal.y + 1.6*variation));
	ground = mix(vec3(0.57,0.49,0.35),ground,smoothstep(4.5,6.6,UV.y));
	float road = abs(UV.x + 0.05*sin(pos.z*1.7));
	float rut = 1.0 - smoothstep(0.09,0.31,abs(road - 0.94));
	vec3 sand = mix(vec3(0.76,0.61,0.4),vec3(0.65,0.47,0.29),rut);
	sand += (speck - 0.5)*0.065 + variation*0.035;
	float track = 1.0 - smoothstep(1.84,2.52,road + 0.18*variation + speck*0.12);
	if (route_length > 0.0) {
		track *= smoothstep(15.0, 22.0, min(-pos.z, route_length + pos.z) + variation);
	}
	ground = mix(ground,sand,track);
	ALBEDO = ground + (speck - 0.5)*0.026;
	ROUGHNESS = 0.94;
}
