shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://levels/world/relief.gdshaderinc"
#include "res://assets/havens/fade.gdshaderinc"
#include "res://assets/havens/wet_cloth.gdshaderinc"

// Grain stores three tiling height fields, with UV axes in bind-space metres.
// The surface IDs and roughness in Finish match tools/road_enemies/sculpt.py.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform float recoil : hint_range(0.0, 1.0) = 0.0;
uniform vec2 glance;
uniform vec3 coat = vec3(1.0);


vec3 iris(vec2 uv, vec3 tint) {
	vec2 p = uv - glance;
	float r = length(p);
	float px = max(.001, fwidth(r));
	float iris = 1.0 - smoothstep(.77-px, 1.0+px, r);
	float pupil = smoothstep(.46-px, .50+px, r);
	vec2 ray = p / max(.002, r);
	float fleck = texture(grain, ray * .105 + r * .011).g;
	float spokes = texture(grain, ray * .046 + r * .015).r;
	float fibres = .16 + .53*fleck + .46*spokes;
	vec3 ink = tint * iris * pupil * fibres * (1.-.52*p.y);
	ink *= .92 - .75*smoothstep(.57, 1., r);
	ink += tint * vec3(1.,.75,.4) * .28 * (1. - smoothstep(.015,.095,abs(r-.52)));
	ink += vec3(1.,.97,.91) * (1. - smoothstep(.029,.128,length(p - vec2(.28,.28))));
	ink += vec3(.52,.67,.91) * (1. - smoothstep(.02,.068,length(p - vec2(.47,.19))));
	return mix(ink,tint*.65,smoothstep(.22,1.08,px));
}


void fragment() {
	if (outside_crowd(VERTEX, FRAGCOORD.xy)) {
		discard;
	}
	int surface = int(UV2.x * 16. + .5);
	vec3 data = texture(grain, UV * 2.67).rgb - .5;
	vec3 small = texture(grain, UV * 5.35 + .38).rgb - .5;
	vec3 color = COLOR.rgb;
	float rough = UV2.y;
	float relief = data.g * .00092;
	float variation = data.g * .32 + small.g * .31;
	float metal = 0.;
	vec3 light = vec3(0.);
	if (surface == 1) {
		color *= coat;
		float hair = data.r + .43*small.r;
		variation = 1.52*hair + .41*data.g;
		relief = hair * .00275;
		rough += data.r * .36;
		RIM = .12;
		RIM_TINT = .88;
	} else if (surface == 3 || surface == 9) {
		metal = surface == 9 ? .69 : .76;
		rough += data.g*.57 + .07;
		variation += .58 * data.g;
	} else if (surface == 4 || surface == 2) {
		relief = data.g * (surface == 4 ? .0021 : .00055) + .00039*small.g;
		variation += .59*data.g;
		rough += .32*data.g;
	} else if (surface == 5) {
		relief = data.b * .0014;
		variation += .75 * data.b;
	} else if (surface == 6 || surface == 13) {
		vec3 fire = iris(UV,color);
		float upper = 1.45-2.85*blink;
		float lid = smoothstep(upper-.08, upper+.02, UV.y);
		if (surface == 13) {
			float d = length(UV-glance);
			float px = max(.01, fwidth(d));
			vec3 sclera = vec3(.4,.31,.25) * (1.-.77*smoothstep(1.,2.55,d));
			color = mix(fire + .007, sclera, smoothstep(1.-px, 1.+px, d));
			color = mix(color, vec3(.215,.082,.046), lid);
			light = fire * .075 * (1.-lid);
		} else {
			color = mix(fire * .7 + .007, vec3(.046,.029,.026), lid);
			light = fire * .38 * (1.-lid);
		}
		rough = mix(.19,.62,lid);
		relief = 0.;
		variation = 0.;
	} else if (surface == 8) {
		rough += small.g * .18;
	} else if (surface == 10 || surface == 7) {
		variation += data.r * .8;
		relief += data.r * .0006;
	} else if (surface == 11) {
		metal = .73;
		vec2 link = UV * vec2(56., 80.);
		link.x += .5 * mod(floor(link.y), 2.);
		float ring = 1.0-smoothstep(.063,.22,abs(length(fract(link)-.5)-.33));
		variation += (ring-.51) * (1.0-smoothstep(.1,.6,length(fwidth(link))));
		relief += ring * .002;
	} else if (surface == 12) {
		variation += data.b * .48;
		relief += data.b * .0014;
	}
	color *= max(.19,1.+variation);
	ALBEDO = OUTPUT_IS_SRGB ? pow(max(color,vec3(0.)),vec3(.513)) : color;
	NORMAL = relief_normal(VERTEX, NORMAL, relief);
	METALLIC = metal;
	ROUGHNESS = clamp(rough,.17,.94);
	SPECULAR = .5;
	if (rain_wetness > 0. && surface != 6 && surface != 13) {
		wet_cloth(ALBEDO, ROUGHNESS, SPECULAR, METALLIC, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
	}
	EMISSION = light + recoil * (.025 + .25 * ALBEDO) * vec3(1.,.37,.19);
}
