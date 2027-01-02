shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://assets/havens/fade.gdshaderinc"
#include "res://player/skin/palette.gdshaderinc"

uniform sampler2D fibres : repeat_enable, filter_linear_mipmap;
uniform bool stains = true;

void fragment() {
	if (outside_crowd(VERTEX, FRAGCOORD.xy)) {
		discard;
	}
	vec3 colour = COLOR.rgb;
	vec3 grain = texture(fibres,UV * 3.2).rgb - .5;
	float width = max(.0001,length(fwidth(UV)));
	float thread = sin(UV.x*2340.)*sin(UV.y*2450.)*(1.-smoothstep(.0004,.002,width));
	float wash = texture(fibres,UV*.37).b-.5;
	float bloom = UV2.y;
	float mark = stains && bloom>0. ? smoothstep(.33, .85, bloom + .59*grain.g + .32*wash) : 0.;
	colour = mix(colour, vec3(.34,.088,.072), mark);
	colour *= 1. + grain.b*.41 + wash*.32 + .15*thread;
	ALBEDO = albedo_from_swatch(colour * mix(.26,1.,UV2.x));
	ROUGHNESS = clamp(.85-.18*grain.r-.21*mark,.4,1.);
	SPECULAR = .22 + .26*mark;
}
