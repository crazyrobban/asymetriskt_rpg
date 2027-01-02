shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D roof_map : filter_nearest, repeat_disable;
uniform vec2 roof_corner;
uniform float roof_span;
uniform float strength = 0.0;
varying float opacity;
varying float sparkle;
varying float impact;
varying float softness;

void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 point;
	impact = VERTEX.z;
	softness = 0.0;
	sparkle = COLOR.a;
	opacity = 0.0;
	if (impact > 0.5) {
		// Brief sprays jump off the first surface open to the sky. Each
		// cycle picks a fresh landing site fixed in the world, not to the eye.
		float t = TIME * (0.91 + 0.83 * COLOR.a) + COLOR.b;
		float age = fract(t) * 3.28;
		vec2 seed = fract(COLOR.rg + floor(t) * vec2(0.517, 0.773)) * 18.0;
		vec2 offset = mod(seed - eye.xz + 9.0, 18.0) - 9.0;
		vec2 center = eye.xz + offset;
		float y = textureLod(roof_map, (center - roof_corner) / roof_span, 0.0).r;
		float weight = 1.0 - smoothstep(5.1, 8.86, length(offset));
		weight *= 1.0 - smoothstep(2.6, 5.3, abs(y - eye.y));
		float size = mix(0.49, 1.0, COLOR.b);
		float lift = max(0.0, age * (1.0 - age) * 0.32);
		point = vec3(center.x, y + 0.014, center.y);
		point += right * (UV.x - 0.5) * (0.049 + age * 0.143) * size;
		point.y += (UV.y * 0.059 + lift * 0.41) * size;
		opacity = weight * (1.0 - smoothstep(0.24, 1.0, age)) * strength * mix(0.58, 1.0, strength);
		softness = age;
	} else {
		// Integrate a steady drift and a travelling gust. The drop tilts
		// along its instantaneous velocity rather than rotating with the camera.
		float mass = COLOR.a * COLOR.a;
		float speed = mix(4.6, 10.1, COLOR.a);
		vec3 size = vec3(23.0, 14.0, 23.0);
		vec3 flow = vec3(0.147 + 0.072 * COLOR.g, -1.0, 0.048 + COLOR.b * 0.061);
		vec3 seed = COLOR.rgb * size;
		float front = TIME * 1.65 - dot(seed.xz, vec2(0.081, 0.042));
		vec2 gust = vec2(0.52, 0.25) + vec2(-0.15, 0.22) * (COLOR.b - 0.5);
		vec3 drift = flow * (speed * TIME);
		drift.xz += gust * sin(front);
		flow.xz += gust * cos(front) * (1.65 / speed);
		vec3 d = mod(seed + drift - eye + 0.5 * size, size) - 0.5 * size;
		vec2 cell = (eye.xz + d.xz - roof_corner) / roof_span;
		float ceiling = textureLod(roof_map, cell, 0.0).r;
		float r = length(d);
		float fade = smoothstep(0.46, 1.32, r) * (1.0 - smoothstep(8.7, 11.35, r));
		fade *= 1.0 - smoothstep(5.4, 6.93, abs(d.y));
		fade *= smoothstep(0.036, 0.18, eye.y + d.y - ceiling);
		// Light showers thin out and lose their heavier drops first.
		float density = smoothstep(0.0, 0.2, sqrt(strength) * 0.78 + 0.42 - COLOR.a);
		softness = 1.0 - smoothstep(0.65, 2.85, r);
		float width = (0.0048 + 0.0052 * mass + 0.0021 * r) * (1.0 + 1.62 * softness);
		float trail = speed * (0.009 + 0.011 * mass);
		point = eye + d + right * (UV.x - 0.5) * width + flow * (UV.y - 0.5) * trail;
		float glint = sin(TIME * 6.3 + COLOR.b * 72.0 + d.y * 1.9);
		sparkle = 0.27 + 0.56 * COLOR.g + 0.17 * glint;
		opacity = fade * density * sqrt(strength) * (0.49 + 0.29 * mass) * (1.0 - 0.48 * softness);
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point, 1.0);
	if (opacity < 0.004) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 tint;
	float coverage;
	if (impact > 0.5) {
		// Broken crown with a few bright tips and a soft, short-lived spray.
		float column = (p.x + 1.0) * 3.0;
		float seed = fract(floor(column) * (sparkle + 0.467) + sparkle);
		float h = -0.51 + seed * 1.16 - softness * (0.25 + 0.56 * seed);
		vec2 bead = vec2((fract(column) - 0.5) * 2.67, (p.y - h) * 3.4);
		float splash = 1.0 - smoothstep(0.0, 0.87, dot(bead, bead));
		float mist = max(0.0, 1.0 - dot(p, p));
		coverage = (0.42 + 0.34 * seed) * splash + 0.16 * mist;
		tint = mix(vec3(0.58, 0.71, 0.81), vec3(0.86, 0.92, 0.96), sparkle);
	} else {
		float drop = smoothstep(0.25, 0.71, p.y) * (1.0 - smoothstep(0.73, 1.0, p.y));
		float blur = 0.57 + 0.39 * drop + 0.25 * softness;
		float edge = 1.0 - smoothstep(0.0, blur, abs(p.x));
		coverage = edge * (0.42 * smoothstep(-1.0, 0.25, p.y) + 0.52 * drop) * (1.0 - smoothstep(0.76, 1.0, p.y));
		tint = mix(vec3(0.28, 0.41, 0.52), vec3(0.89, 0.945, 0.99), sparkle);
		tint += vec3(0.143, 0.116, 0.079) * drop;
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
	ALPHA = opacity * coverage;
}
