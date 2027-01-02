shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://assets/havens/fade.gdshaderinc"
#include "res://player/skin/palette.gdshaderinc"
#include "res://assets/havens/wet_cloth.gdshaderinc"

// The upper body uses the original rig's elbow folds. The tunic, belts
// and mantle have their occlusion baked into UV2.x in the mesh builder.
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap;
uniform vec3 dye : source_color;
uniform vec3 trim : source_color;
uniform float worn = 0.0;
uniform bool sleeves = false;

void fragment() {
	if (outside_crowd(VERTEX, FRAGCOORD.xy)) {
		discard;
	}
	vec3 base = swatch(dye);
	vec3 trim_color = swatch(trim);
	vec3 cloth = COLOR.rgb;
	float ao = UV2.x;
	int k = int(round(255. * COLOR.a));
	float grain = texture(fibres,UV * 3.2).b - 0.5;
	float nap = texture(fibres,UV * 0.59).r - 0.5;
	float roll = texture(fibres,UV * 0.22).r - 0.5;
	float broad = length(fwidth(UV));
	float weft = sin(UV.x*1530.) * sin(UV.y*2210.) * (1.-smoothstep(.00035, .002, broad));
	if (sleeves) {
		ao = 1.;
		k = 1;
		float cuff = min(abs(UV2.y-.962), abs(UV2.y-1.026));
		float edging = 1.-smoothstep(.004,.008,cuff);
		float wrist = 1.-smoothstep(1.025,1.04,UV2.y);
		cloth = mix(base,trim_color,wrist);
		cloth = mix(cloth,vec3(.76,.55,.31),edging);
	} else if (k == 35) {
		cloth *= base;
	} else if (k == 36) {
		cloth *= trim_color;
	}
	float metal = float(k == 5 || k == 6);
	float leather = float(k == 4);
	float dirt = smoothstep(-.095, .19, nap*.78 + roll + .22*grain) * worn;
	float weave = grain * .42 + nap * .21 + weft * .085;
	weave += leather * (.34*nap + .15*grain);
	cloth *= 1. + weave - dirt * .35;
	cloth = mix(cloth,vec3(.31,.252,.18), dirt*.21);
	ALBEDO = albedo_from_swatch(clamp(cloth * mix(.35,1.,ao),vec3(.0),vec3(1.)));
	SPECULAR = mix(.24,.56,metal) * ao;
	ROUGHNESS = clamp(.84 - .24*leather - .46*metal - .29*grain, .19, .98);
	METALLIC = metal*.55;
	RIM = .12*(1.-metal);
	RIM_TINT = .65;
	wet_cloth(ALBEDO, ROUGHNESS, SPECULAR, METALLIC, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
}
