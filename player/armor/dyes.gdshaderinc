#include "res://player/waterline.gdshaderinc"

// Each wearer dries independently, even when two outfits share a dye material.
instance uniform float rain_wetness : instance_index(6) = 0.0;

float rain_film(vec3 facing, float grain) {
	float exposure = smoothstep(-.44, .68, facing.y);
	return clamp(rain_wetness * (.68 + .39*exposure + .26*grain), 0., 1.);
}

uniform int family = 0;
uniform bool custom_dye = false;
uniform int wear_grade = 0; // 0 field-worn, 1 damaged, 2 pristine
uniform vec4 plate : source_color;
uniform vec4 edging : source_color;
uniform vec4 wool : source_color;
uniform vec4 lining_dye : source_color;
uniform vec4 thread_dye : source_color;
// Forging slopes, oxide mask and signed gouges in one tile.
uniform sampler2D patina : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;

float rule(float d, float half_width, float aa) {
	return 1. - smoothstep(half_width-aa, half_width+aa, abs(d));
}

// A chain of eye-shaped leaves, interrupted by hammered dots at the tips.
float scroll(vec2 uv, float aa) {
	float x = (fract(uv.x / 34. + .5) - .5) * 34.;
	vec2 leaf = vec2(x, abs(uv.y));
	float arc = length(vec2(leaf.x, leaf.y + 21.)) - 26.;
	float wire = rule(arc, .81, aa);
	float seed = rule(length(vec2(abs(x)-16.,uv.y)), 1.63, aa);
	return max(max(wire, seed), rule(length(leaf*vec2(.38,1.)), 1.85, aa));
}
