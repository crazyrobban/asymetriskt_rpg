// One capsule per party member. Head W increases with travel speed.
// Use each branch's rest position so a bush parts around a passing body.
uniform int walker_count = 0;
uniform vec4 brush[8];

vec3 part_foliage(vec3 base, vec3 point, float reach, float height, float stiffness) {
	vec3 bend = vec3(0.);
	for (int i = 0; i < walker_count; i++) {
		vec4 head = brush[2*i];
		vec3 relative = base - head.xyz;
		if (dot(relative, relative) > 16.) {
			continue;
		}
		vec2 trail = brush[2*i+1].xz - head.xz;
		vec2 offset = point.xz - head.xz;
		float t = clamp(dot(offset, trail) / max(.001, dot(trail,trail)), 0., 1.);
		vec2 away = offset - t*trail;
		float radius = reach + .13 * head.w;
		float press = 1.-smoothstep(.013, radius*radius, dot(away,away));
		press *= (1.-.49*t)*(1.-smoothstep(.49,1.43,abs(relative.y)));
		away -= trail * .19;
		vec2 direction = away * inversesqrt(.026 + dot(away,away));
		bend += vec3(direction.x,-.46*press,direction.y) * press * (.77+.23*head.w);
	}
	float flex = smoothstep(.015,.84,height) * min(1.18,height);
	return bend * (stiffness*flex * inversesqrt(1.+.42*dot(bend,bend)));
}
