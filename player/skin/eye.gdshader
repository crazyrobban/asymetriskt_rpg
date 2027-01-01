shader_type spatial;

#include "res://player/skin/palette.gdshaderinc"

uniform vec4 iris : source_color;
uniform bool female;
uniform vec2 lid_shape;
uniform float closed;
varying float reflection;

void fragment() {
	// Planar coordinates across the domed cornea. Keep the iris circular
	// when the eye spacing and aperture change.
	vec2 p = (UV - vec2(.5,.558))*2.071;
	if (female) {
		// Compensate for the wider eye insert to keep the limbal ring round.
		p = (UV - vec2(.5,.483))*vec2(2.067,1.835);
	}
	float r = length(p);
	float a = atan(p.y, p.x);
	// Offset the radial strands with a less regular ring at the collarette.
	float rings = sin(17.*a+2.*sin(6.*a)+5.*r);
	float fibres = .105*sin(47.*a+9.*r+rings)+.082*cos(33.*a-7.6*r)
			+.128*sin(74.*a+sin(36.*a)+r*7.+rings);
	float fine = 1.-smoothstep(.075,.205,length(fwidth(p)));
	float inner = r+.05*sin(25.*a+3.*sin(18.*a))+.055*rings;
	vec3 color = mix(swatch(iris.rgb),vec3(.264,.297,.323),female ? .336 : .299);
	color *= 1.0+.51*p.y+fine*(fibres+.064*rings);
	color = mix(color, vec3(.48,.34,.173), .51*(1.-smoothstep(.41,.67,inner)));
	color *= 1.-.68*smoothstep(.76,1.01,r+.022*rings);
	float pupil = smoothstep(.383,.467,r);
	if (female) {
		// Blend broad radial fans with smaller breaks in the iris. The
		// smaller fibres fade with the pixel footprint before they can shimmer.
		float wave = sin(19.*a+.9*rings+8.*r);
		float spoke = cos(39.*a-3.1*inner+sin(28.*a)+r*7.);
		float ring = r+.033*wave+.024*rings;
		float crypts = max(.0, sin(24.*a+1.6*wave+5.*r));
		float frill = exp(-48.*(ring-.565)*(ring-.565));
		float furrow = .5+.5*cos(76.*ring+1.4*spoke);
		color *= .93 + fine*(.143*spoke+.117*sin(106.*a+9.*inner+spoke)
				+.078*wave-.22*frill*crypts-.076*furrow*smoothstep(.64,.82,r));
		color = mix(color, vec3(.30,.34,.33), .273);
		color += vec3(.082,.045,.009)*frill*(.7+.3*wave)*fine;
		color *= 1.-.55*smoothstep(.803,.989,ring);
		pupil = smoothstep(.355,.434,r);
	}
	color = mix(vec3(.014,.012,.017),color,pupil);

	// The shadow at the edge of the sclera follows the aperture and tilt.
	float corner = smoothstep(1.02,2.4,r);
	float vein = sin(17.*p.y+5.*p.x+sin(7.*p.x));
	vec3 white;
	float water;
	float shadow;
	float meniscus = .0;
	float duct = .0;
	if (female) {
		// Red marks the eye side so positive x always points toward the temple.
		float x = p.x*(2.*COLOR.r-1.);
		float offset = .07*x + .45*lid_shape.y*smoothstep(-.1,2.2,x);
		float opening = lid_shape.x*(1.-closed);
		float top = -.676+.123*x*x-.36*opening-offset;
		float bottom = .852-.075*x*x+.19*opening-.33*offset;
		float d = p.y-mix(top,bottom,closed);
		float lower = bottom-p.y;
		duct = smoothstep(1.33,1.98,-x+.32*p.y);
		white = mix(vec3(.724,.707,.69),vec3(.572,.284,.255),.42*corner+.57*duct);
		// Thin capillaries run in from the corners and fade before the iris.
		float strand = sin(9.7*p.y+sin(4.3*p.x+.8)+.53*cos(7.*p.x)+1.4*x);
		white.gb *= 1.-.083*fine*corner*smoothstep(.94,1.,strand);
		meniscus = exp(-169.*lower*lower);
		water = 1.-smoothstep(-.31,-.025,lower);
		float light = smoothstep(-.21,1.43,d);
		shadow = mix(.103+.744*light,.233+.560*light,smoothstep(.94,1.10,r));
		shadow *= .60+.40*smoothstep(-.096,.311,lower);
		shadow *= 1.-.31*corner;
	} else {
		white = mix(vec3(.71,.681,.641),vec3(.61,.282,.243),corner);
		water = smoothstep(.69,1.06,p.y+.074*abs(p.x));
		float lid = smoothstep(-.41,.57,p.y-.064*p.x*p.x);
		shadow = mix(.046+.676*lid,.207+.656*lid,smoothstep(.94,1.37,r));
	}
	white.gb *= 1.-(female ? .082*fine : .145)*corner*smoothstep(.91,1.,vein);
	color = mix(color,white,female ? smoothstep(.957,1.079,r) : smoothstep(.92,1.085,r));
	color = mix(color,vec3(.409,.168,.141),.56*water);
	ALBEDO = albedo_from_swatch(color*shadow);

	// Soft catchlight with two smaller tear-film glints. Let it follow
	// the view across the cornea and go dark with the scene.
	vec2 q = p + (VIEW.xy-NORMAL.xy)*vec2(.28,-.37);
	if (female) {
		q += vec2(.015,.102);
	}
	vec2 glint = (q-vec2(.35,-.181))/vec2(.112,.064);
	vec2 small = (q-vec2(.19,-.126))/.038;
	vec2 strip = (q-vec2(.59,-.116))/vec2(.234,.041);
	reflection = 1.04*exp(-dot(glint,glint))+.72*exp(-dot(small,small));
	reflection += .082*exp(-dot(strip,strip));
	reflection += .019*exp(-.054*dot(glint,glint));
	reflection += .139*water*max(.0,cos(39.*q.x+q.y*7.7));
	if (female) {
		// The dark upper lid reflects in the tear film, with a bright
		// broken edge where the curved cornea picks up the sky.
		float horizon = q.y+.229+.157*q.x*q.x;
		float sky = exp(-18.*horizon*horizon-.76*q.x*q.x);
		float broken = .52+.21*cos(q.x*10.+2.8*q.y)+.18*sin(q.x*23.+6.2*q.y);
		float speck = .5+.5*cos(q.x*24.+q.y*8.);
		vec2 gleam = (q-vec2(-.36,-.208))/vec2(.191,.052);
		reflection *= .96;
		reflection += sky*(.012+.033*broken)+.078*exp(-dot(gleam,gleam));
		reflection += .164*meniscus*(.29+.71*speck)+.044*duct*speck;
		reflection *= 1.-smoothstep(.24,.89,closed);
	}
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
