shader_type spatial;
uniform float facet = 1.0;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec3 axis = normalize(local_point - vec3(0., 0.99, 0.));
	float edge = 1.0 - clamp(dot(VIEW, NORMAL), 0., 1.);
	float flame = sin(8.7 * local_point.y - TIME * 3.1 + axis.x * 2.4 + axis.z);
	float heart = (0.50 + 0.21 * flame - 0.26 * abs(axis.y)) * facet;
	vec3 fire = mix(vec3(0.82, 0.025, 0.006), vec3(1., 0.65, 0.10), heart);
	fire += pow(edge, 3.) * vec3(0.16, 0.18, 0.11);
	ALBEDO = fire * 0.36;
	EMISSION = fire * facet * (0.91 + 0.13 * flame);
	ROUGHNESS = 0.22;
}
