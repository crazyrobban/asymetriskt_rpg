shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://assets/havens/fade.gdshaderinc"
#include "res://player/skin/palette.gdshaderinc"
#include "res://assets/havens/wet_cloth.gdshaderinc"

uniform vec3 skin : source_color;
uniform vec3 hair : source_color;
uniform vec3 sleeves : source_color = vec3(.32, .21, .19);

void fragment() {
	if (outside_crowd(VERTEX, FRAGCOORD.xy)) {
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
	wet_cloth(ALBEDO, ROUGHNESS, SPECULAR, METALLIC, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
}
