shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://player/skin/palette.gdshaderinc"
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform bool stains = true;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

void fragment() {
	vec2 p = UV - .5;
	float shadow = 1.-smoothstep(.15,.5,length(p));
	float smear = 0.;
	if (stains) {
		float wash = texture(patina,world*1.1).r-.5;
		float grain = texture(patina,world*4.2).r-.5;
		float radius = length((p+vec2(.078,-.084))*vec2(1.,1.43));
		smear = (1.-smoothstep(.215,.273,radius+.32*wash + .094*grain))*shadow;
	}
	ALBEDO = albedo_from_swatch(mix(vec3(.028,.021,.023),vec3(.236,.027,.02),smear));
	ALPHA = .61*shadow + .34*smear;
}
