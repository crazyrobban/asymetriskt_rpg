shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://levels/world/wind.gdshaderinc"
#include "res://player/skin/palette.gdshaderinc"

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 dye : source_color;
uniform float phase;
uniform float torn = 1.0;

void vertex() {
	vec2 gust = wind_at(MODEL_MATRIX[3].xz, phase, TIME);
	float fold = UV.x * 17.4 + phase + TIME*2.7 - UV.y*3.1;
	float belly = sin(UV.y*2.96)*.15;
	VERTEX.z += UV.y*(.133*sin(fold) + .27*gust.x) + belly;
	VERTEX.x += UV.y*UV.y*(.31*gust.y+.06*cos(fold*1.6));
	VERTEX.y += UV.y*(.068*sin(fold)+.129*gust.x)+abs(UV.x-.5)*.51*pow(UV.y,4.);
	NORMAL.x += UV.y * -.73*cos(fold);
}

void fragment() {
	vec2 p = (UV-vec2(.5,.364))*vec2(1.,2.15);
	vec2 at = UV*vec2(.88,1.77)+vec2(.04,.081)*phase;
	float a = atan(p.y,p.x);
	float r = length(p);
	float grunge = texture(clouds,at).x;
	float thread = texture(clouds,at*vec2(1.,.026)).x;
	float hole = texture(clouds,at*vec2(.86,.43)).r;
	float edge = min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)*2.1);
	float hem = 1.-smoothstep(.004,.012,abs(edge-.049));
	float tooth = .195+.13*pow(.5+.5*cos(a*12.),3.);
	float disk = (1.-smoothstep(tooth-.012,tooth,r))*smoothstep(.126,.133,r);
	disk += 1.-smoothstep(.008,.015,abs(r-.106));
	float swords = 0.;
	for (int i = -1; i<=1; ++i) {
		vec2 blade = (UV-vec2(.5+float(i)*.138,.55))*vec2(1.,2.15);
		float h = blade.y-abs(float(i))*.067;
		float x = abs(blade.x);
		float long_iron = step(x,min(.021,(.441-h)*.274))*step(-.097,h);
		swords += max(long_iron,step(x,.067)*step(abs(h-.028),.015));
	}
	float soil = .62*grunge+.38*thread;
	if (UV.y > 1.0 - torn*(.42*pow(1.-thread,1.28) + .099*grunge)
			|| (hole - .22*grunge < .032*torn && UV.y>.26)) {
		discard;
	}
	vec3 trim = albedo_from_swatch(vec3(.917,.637,.29));
	vec3 cloth = mix(dye,trim,clamp(disk+hem+swords,0.,1.));
	ALBEDO = cloth * (.37+.94*soil) * (1.-torn*.46*smoothstep(.24,.91,UV.y));
	ROUGHNESS = .92;
}
