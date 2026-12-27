shader_type spatial;

#include "res://player/skin/palette.gdshaderinc"

uniform vec4 iris : source_color;
uniform bool female;
varying float reflection;

void fragment() {
	// Planar coordinates across the domed cornea. Keep the iris circular
	// when the eye spacing and aperture change.
	vec2 p = (UV - vec2(.5, female ? .548 : .558)) * (female ? 1.949 : 2.071);
	float r = length(p);
	float a = atan(p.y, p.x);
	// Offset the radial strands with a less regular ring at the collarette.
	float rings = sin(17.*a+2.*sin(6.*a)+5.*r);
	float fibres = .105*sin(47.*a+9.*r+rings)+.082*cos(33.*a-7.6*r)
			+.128*sin(74.*a+sin(36.*a)+r*7.+rings);
	float fine = 1.-smoothstep(.075,.205,length(fwidth(p)));
	float inner = r+.05*sin(25.*a+3.*sin(18.*a))+.055*rings;
	vec3 color = mix(swatch(iris.rgb),vec3(.264,.297,.323),female ? .48 : .299);
	color *= 1.0+.51*p.y+fine*(fibres+.064*rings);
	color = mix(color, vec3(.48,.34,.173), .51*(1.-smoothstep(.41,.67,inner)));
	color *= 1.-.68*smoothstep(.76,1.01,r+.022*rings);
	color = mix(vec3(.014,.012,.017),color,smoothstep(.383,.467,r));

	// The limbal ring darkens under the upper lid. Let some of the red
	// of the tear ducts show through the sclera near the corners.
	float corner = smoothstep(1.02,2.4,r);
	vec3 white = mix(vec3(.71,.681,.641),vec3(.61,.282,.243),corner);
	float vein = sin(17.*p.y+5.*p.x+sin(7.*p.x));
	white.gb *= 1.-.145*corner*smoothstep(.91,1.,vein);
	color = mix(color,white,smoothstep(.92,1.085,r));
	float lid = smoothstep(-.41,.57,p.y-.064*p.x*p.x);
	float water = smoothstep(.69,1.06,p.y+.074*abs(p.x));
	color = mix(color,vec3(.409,.168,.141),.56*water);
	float shadow = mix(.046+.676*lid,.207+.656*lid,smoothstep(.94,1.37,r));
	if (female) {
		// Less overhang from the shallower brow.
		shadow = mix(.261+.632*lid,.344+.477*lid,smoothstep(.94,1.37,r));
	}
	ALBEDO = albedo_from_swatch(color*shadow);

	// Soft catchlight with two smaller tear-film glints. Let it follow
	// the view across the cornea and go dark with the scene.
	vec2 q = p + (VIEW.xy-NORMAL.xy)*vec2(.28,-.37);
	if (female) {
		q += vec2(-.04,.074);
	}
	vec2 glint = (q-vec2(.35,-.181))/vec2(.112,.064);
	vec2 small = (q-vec2(.19,-.126))/.038;
	vec2 strip = (q-vec2(.59,-.116))/vec2(.234,.041);
	reflection = 1.04*exp(-dot(glint,glint))+.72*exp(-dot(small,small));
	reflection += .082*exp(-dot(strip,strip));
	reflection += .019*exp(-.054*dot(glint,glint));
	reflection += .139*water*max(.0,cos(39.*q.x+q.y*7.7));
	ROUGHNESS = .239;
	SPECULAR = .385;
}

void light() {
	float nl = max(0.,dot(NORMAL,LIGHT));
	vec3 radiance = LIGHT_COLOR * (ATTENUATION/PI);
	DIFFUSE_LIGHT += radiance*(nl*.912+.088);
	float spec = pow(max(.0,dot(NORMAL,normalize(VIEW+LIGHT))),167.);
	SPECULAR_LIGHT += radiance*(reflection*vec3(.79,.88,1.)+.023*spec)*nl;
}
