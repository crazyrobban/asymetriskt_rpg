shader_type spatial;

// Alpha is a material tag baked into the opaque vertex colours (architecture.gd).
// Project onto the face of each wall, even on octagonal towers and sloping roofs.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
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

vec3 courses(vec2 p, vec3 tint, float stain, bool roof) {
	vec2 q = p * (roof ? vec2(3.55, 4.7) : vec2(1.31, 2.45));
	float filter_width = max(length(fwidth(q)) * 0.52, 0.012);
	q += (roof ? 0.025 : 0.08) * stain;
	float row = floor(q.y);
	q.x += row * 0.5;
	if (!roof) {
		q.x *= 0.96 + 0.18 * sin(11.53 * row);
	}
	float block = random_block(floor(q)) - 0.5;
	vec2 edge = 0.5 - abs(fract(q) - 0.5);
	float d = min(edge.x * 1.53, edge.y);
	float shade = smoothstep(0.008 - filter_width, 0.049 + filter_width, d);
	float bevel = 1.0 - smoothstep(0.045, 0.112 + filter_width, d);
	float wear = smoothstep(0.01, 0.26, fract(q.y));
	float light = roof ? 0.96 + 0.20 * (1.0 - fract(q.y)) : 0.99 + bevel * (wear * 0.26 - 0.08);
	vec3 result = tint * (light + 0.29 * block) * (0.62 + 0.38 * shade);
	return mix(result, tint, smoothstep(0.12, 0.57, filter_width));
}

void fragment() {
	vec3 p = local_point;
	vec3 face = normalize(local_face);
	vec3 side = vec3(face.z, 0.0, -face.x);
	side = length(side) < 0.01 ? vec3(1.,0.,0.) : normalize(side);
	vec2 uv = vec2(dot(side,p),dot(cross(face,side),p));
	float stain = texture(patina, uv * 0.188).r - 0.5;
	float grit = texture(patina, uv * 1.264).r - 0.5;
	float tag = COLOR.a;
	vec3 base = COLOR.rgb;
	if (tag < 0.1) {
		EMISSION = base * vec3(1.28, 0.91, 0.5);
	} else if (tag < 0.50) {
		base = courses(uv, base, grit, tag > 0.30);
		base *= 0.99 + 0.22 * stain + 0.18 * grit;
	} else if (tag < 0.7) {
		vec2 grain_uv = abs(face.y) < 0.5 ? uv : uv.yx;
		float grain = texture(patina, grain_uv * vec2(1.57, 0.093) + stain * 0.037).r;
		base *= 0.84 + 0.31 * grain + 0.17 * grit + 0.2 * stain;
	} else {
		base *= 1.0 + 0.16 * stain + 0.14 * grit;
	}
	base *= mix(0.69, 1.0, smoothstep(-0.15, 1.12, p.y + stain * 0.6));
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(max(base,vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.87;
}
