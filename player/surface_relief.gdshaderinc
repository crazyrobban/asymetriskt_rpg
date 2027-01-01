// The generated meshes have no tangents. Use the actual UV gradients so
// small dents turn with the skinned panel, even on a raised or mirrored arm.
vec3 relief_normal(vec3 n, vec3 point, vec2 uv, vec2 slope) {
	vec3 a = cross(dFdy(point), n);
	vec3 b = cross(n, dFdx(point));
	vec3 t = a * dFdx(uv.x) + b * dFdy(uv.x);
	vec3 v = a * dFdx(uv.y) + b * dFdy(uv.y);
	float span = max(max(dot(t,t), dot(v,v)), 1.e-14);
	return normalize(n - (t*slope.x + v*slope.y) * inversesqrt(span));
}
