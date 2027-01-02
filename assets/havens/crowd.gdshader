shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://player/skin/palette.gdshaderinc"

uniform vec3 skin : source_color;
uniform vec3 hair : source_color;
uniform vec3 sleeves : source_color = vec3(.32, .21, .19);

void fragment() {
	// Screen-door coverage keeps distant clothes in the opaque depth pass.
	float fade = smoothstep(82.0, 102.0, length(VERTEX));
	if (fade > 0.0 && fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584)))) < fade) {
		discard;
	}
	vec3 base = COLOR.rgb;
	int pigment = int(round(255. * COLOR.a));
	if (pigment == 1) {
		base *= swatch(skin);
	} else if (pigment == 2) {
		base *= swatch(hair);
	} else if (pigment == 3) {
		base *= swatch(sleeves);
	}
	// The individual links are subpixel across the street. Broaden the
	// reflection so an entire sleeve of mail doesn't read as one plate.
	float metal = float(pigment == 4) + .43 * float(pigment == 5);
	ALBEDO = albedo_from_swatch(base);
	METALLIC = .44 * metal;
	ROUGHNESS = .77 - .32 * metal;
	SPECULAR = .23 + .32 * metal;
}
