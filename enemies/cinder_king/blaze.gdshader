shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float charge : hint_range(0.0, 1.0);
uniform float fury : hint_range(0.0, 1.0);
uniform float ash : hint_range(0.0, 1.0);
uniform float awake = 1.0;
varying float offset;

void vertex() {
	// Blender supplied a moving wick. Rise in world up, regardless of the
	// wing beat. The vertex is already skinned in the skeleton's local space.
	float upper = step(5.5, UV.x);
	offset = sign(VERTEX.x) * 0.22 + step(0.12, COLOR.g) * 0.42;
	float magnitude = mix(0.54, 0.31, upper) * (1.0 + 0.37 * fury + 0.44 * charge);
	magnitude *= 0.23 + 0.77 * awake;
	float bias = sin(TIME * 4.3 + UV.x * 17.0 + offset * 8.0);
	VERTEX.y += UV.y * magnitude * (0.87 + 0.18 * bias) - 0.044;
	VERTEX.x += UV.y * (0.05 * bias + 0.025);
	VERTEX.z += UV.y * (0.035 * bias + 0.07) + 0.06;
}

void fragment() {
	// A continuously increasing clock avoids jumping flame patterns as
	// the boss charges, especially late in a long play session.
	float t = TIME * 0.96 + charge * 0.05;
	vec2 uv = vec2(UV.x * 1.52, UV.y);
	float warp = texture(grain, uv * vec2(0.48, 0.8) - vec2(offset, t * 0.84)).r;
	vec2 plume = uv + vec2((warp - 0.5) * (0.52 + UV.y * 0.44), -t + offset);
	float f = texture(grain, plume * vec2(1.13, 0.51)).r;
	float fleck = texture(grain, plume * vec2(3.52, 1.69) - vec2(0.0, t * 1.04)).r;
	float fire = (f - 0.48) * 1.22 + (fleck - 0.5) * 0.66 + (warp - 0.5) * 0.6 + 0.48 - UV.y;
	float cover = smoothstep(-0.15, 0.16, fire) * smoothstep(0.0, 0.10, UV.y) * (1.0 - smoothstep(0.62, 1.0, UV.y));
	// Reserve white for the hottest threads. The front and back sheets
	// overlap as the wings fold and their radiance adds before bloom.
	float white = smoothstep(0.35, 0.82, fire + 0.06 * fury);
	vec3 flame = mix(vec3(0.95, 0.038, 0.004), vec3(1.93, 0.43, 0.012), smoothstep(-0.05, 0.34, fire));
	flame = mix(flame, vec3(1.62, 0.067, 0.006), fury * (0.78 - white * 0.52));
	ALBEDO = mix(flame, vec3(2.4, 1.81, 0.38 + 0.18 * fury), white);
	ALPHA = cover * (0.68 + 0.20 * charge) * (1.0 - smoothstep(0.0, 0.44, ash));
	ALPHA *= 0.13 + 0.87 * awake;
}
