#include "res://levels/world/weather/ripples.gdshaderinc"

// The shared architecture material also dresses indoor surfaces, so carry
// rain and retained water only on the two exposed bridge batches.
instance uniform vec2 bridge_rain = vec2(0.0);

void wet_surface(vec3 point, float up, float facing, float grain, float dist,
		inout vec3 color, inout float matte, inout float height) {
	float top = smoothstep(0.12, 0.94, up);
	float coat = max(bridge_rain.y, 0.48 * bridge_rain.x) * smoothstep(-0.88, -0.07, up);
	float close = 1.0 - smoothstep(11.0, 37.0, dist);
	float film = coat * (0.66 + 0.34 * top) * clamp(0.95 - 0.21 * grain, 0.64, 1.0);
	float glancing = pow(1.0 - clamp(facing, 0.0, 1.0), 3.0);
	// A thin layer fills the recesses first. Keep distant highlights broad
	// and dim so they don't glitter as a bridge recedes.
	float gloss = mix(0.51, 0.21 + 0.063 * grain, close);
	color *= 1.0 - 0.36 * film;
	color = mix(color, vec3(0.51, 0.62, 0.72), film * (0.06 + 0.64 * glancing) * (0.34 + 0.66 * top));
	matte = mix(matte, gloss, film);
	height *= 1.0 - film * 0.42;
	if (bridge_rain.x > 0.0 && top > 0.0 && dist < 10.0) {
		float drops = raindrop(point.xz * 2.71) + 0.65 * raindrop(point.zx * 3.88 + 3.7);
		float ring = drops * top * bridge_rain.x * (1.0 - smoothstep(4.0, 10.0, dist));
		color += vec3(0.117, 0.153, 0.177) * ring;
		height += 0.0026 * ring;
	}
}
