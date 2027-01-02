shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://player/skin/palette.gdshaderinc"

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec3 coal;

void vertex() {
	coal = VERTEX;
}

void fragment() {
	vec2 p = coal.xz + coal.y*vec2(.31,.67);
	float cinder = texture(clouds, p*1.6).r;
	float ash = texture(clouds, p*4.3).r;
	float heat = .82*cinder + .24*ash + .11*sin(TIME*3.+coal.x*24.+ash*4.);
	float edge = 1.-smoothstep(.41,.66,length(coal.xz));
	vec3 charred = mix(vec3(.07,.036,.034), vec3(.87,.094,.018), smoothstep(.27,.58,heat)*edge);
	ALBEDO = albedo_from_swatch(mix(charred,vec3(1.23,.66,.08),smoothstep(.55,.84,heat)*edge));
}
