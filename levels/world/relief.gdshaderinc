// Perturb a view-space normal by the slope of a height in metres. This works
// on generated surfaces without tangents, including transitions across UV sets.
vec3 relief_normal(vec3 v, vec3 n, float height) {
	vec3 dx = dFdx(v);
	vec3 dy = dFdy(v);
	vec3 a = cross(dy, n);
	vec3 b = cross(n, dx);
	float det = dot(dx, a);
	vec3 slope = (a * dFdx(height) + b * dFdy(height)) * sign(det) / max(abs(det), 1e-8);
	// Bound the slope beside a silhouette and at a grazing angle.
	return normalize(n - slope * inversesqrt(1.0 + 1.8 * dot(slope, slope)));
}
