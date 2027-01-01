shader_type spatial;
render_mode cull_disabled;

#include "res://player/skin/palette.gdshaderinc"

uniform sampler2D fibers : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tint : source_color;
uniform bool brow;
uniform bool layered;
uniform bool female;
varying vec3 strand;
varying float sheen;

void fragment() {
	float t = UV.y;
	float seed = COLOR.g;
	float strip = round(COLOR.b*3.0);
	float u = mix(UV.x,1.0-UV.x,step(.47,seed));
	vec2 uv = vec2((strip+u)*.25, t);
	vec3 sample_fiber = texture(fibers,uv).rgb;
	vec3 tangent = dFdx(VERTEX)*dFdy(u)-dFdy(VERTEX)*dFdx(u);
	// Project onto the interpolated card normal so the highlight stays
	// continuous as a strand turns from one segment to the next.
	vec3 direction = normalize(tangent);
	strand = normalize(direction-NORMAL*dot(NORMAL,direction)*.95);
	// At gameplay distance, sub-pixel locks share a base colour. Scale by
	// pixel footprint so the editor and an orthographic preview still resolve detail.
	float depth = PROJECTION_MATRIX[3][3] > .5 ? 1.0 : -VERTEX.z;
	float pixel = 2.0*depth/(VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]));
	float close = 1.0-smoothstep(.00057,.0031,pixel);
	float detail = close*(1.0-smoothstep(.04,.31,fwidth(u)));
	float border = min(u,1.0-u);
	float coverage = smoothstep(.0,.22,border);
	float end_density = smoothstep(.0,.135,min(t,1.0-t));
	float edge = mix(.87+.13*coverage, .42+.58*coverage, close);
	float cut = sample_fiber.b*end_density*edge;
	if (female && strip > .5) {
		// Interrupt straight root edges with fibres settling at different depths.
		float root_curve = (sin(49.*u+seed*27.)+.69*sin(93.*u-13.*seed))*.017;
		float taper = smoothstep(.034, .16, t + root_curve + .065 * seed);
		cut *= mix(1., .17 + .94 * taper, close);
	}
	if (strip > .5 && cut < .168) {
		discard;
	}
	float hue = mix(.82, .323+1.04*COLOR.r, .2+.8*close);
	float root = mix(.321,1.0,smoothstep(.0,.39,t));
	float band = u*(1.0+1.41*strip)+seed*31.0;
	band += .55*sin(11.0*t+seed*37.0)+.16*cos(25.0*t+4.0*u);
	float fine = close*(1.0-smoothstep(.35,1.04,fwidth(band)));
	float value = strip < .5 ? 1.20 : mix(.877,.38+sample_fiber.r*.96,detail);
	value *= 1.0+fine*(.296*cos(TAU*band)+.154*sin(13.71*band));
	sheen = (strip < .5 ? .336+.39*seed : sample_fiber.g) * root * (brow ? .21 : .61);
	// Occlusion near the roots and broken highlights on individual strands.
	value *= .89+.126*smoothstep(.15,.64,t)+fine*.155*cos(TAU*band*2.37);
	sheen *= .58+.42*close;
	// Tuck a darker underlayer beneath the brighter loose hairs.
	value *= mix(.74,1.0,smoothstep(.22,.67,COLOR.r));
	value = mix(.938,value,close);
	root = mix(.877,root,close);
	NORMAL = dot(NORMAL,VIEW)<0.0 ? -NORMAL : NORMAL;
	if (layered) {
		// Blend each broad lock with finer, irregular fibres. Fade the
		// secondary strands as they become smaller than a pixel.
		float flow = seed * 181.7 + 7.1 * t + sin(t * 11. + seed * 7.);
		float wisp = 2. * band + .38 * sin(flow);
		float sharp = close * (1.-smoothstep(.19,.62,fwidth(wisp)));
		float lock = .89 + .12 * smoothstep(.02,.4,border);
		value = mix(1.04, value, .78) * lock + .21 * sharp * cos(TAU * wisp);
		hue = mix(.96, hue, .72);
		root = mix(.39, 1., root);
		sheen *= 1.08 + .56 * sin(flow + band);
		if (female) {
			// Keep the shorter temple strands visible against dark roots.
			float edge_root = 1.-smoothstep(.0,.256,t);
			float filament = .11*cos(2.4*band-.5*flow)+.078*sin(4.29*band+flow);
			// A lock has a muted core and a few brighter flyaways.
			float tone = smoothstep(.335,.838,COLOR.r);
			float ribbon = .5+.5*cos(TAU*(u-.5)+.46*sin(flow));
			value = mix(.914,value,.69) + filament * detail;
			value *= .71+.31*tone+.13*ribbon*close;
			root = mix(root,1.05,.68)*(1.-.17*edge_root);
			sheen *= (.44+.78*tone+.17*ribbon)*(.82-.54*edge_root);
			sheen *= 1.+.21*detail*sin(39.*u+flow*.47);
			value *= 1.+.17*close*(1.-smoothstep(1.,2.,strip));
			value *= .95+.092*detail*cos(31.*u+.45*flow)+.19*detail*cos(73.*u+1.6*flow);
		}
	}
	vec3 color = swatch(tint.rgb) * root * hue * value * (brow ? .617 : .514)
			* vec3(1.02,.91+.085*seed,.72+.25*seed);
	ALBEDO = albedo_from_swatch(color);
	ROUGHNESS = .62;
	SPECULAR = .185;
}

void light() {
	// The highlight travels along the fibre, even on a flat strip.
	float ndotl = max(0.0,dot(NORMAL,LIGHT));
	float slope = dot(strand,LIGHT);
	float scatter = sqrt(max(.0,1.0-slope*slope));
	vec3 h = normalize(VIEW+LIGHT);
	float th = dot(strand,h);
	float lobe = pow(max(.0,1.0-th*th),female ? 13. : 7.3);
	vec3 radiance = LIGHT_COLOR * (ATTENUATION/PI);
	DIFFUSE_LIGHT += radiance * (.784*ndotl+(female ? .285 : .174)*scatter);
	SPECULAR_LIGHT += radiance * lobe * sheen * .108 * (ndotl+.205);
	if (layered) {
		float grazing = 1.-clamp(dot(NORMAL,VIEW),.0,1.);
		float rim = grazing*grazing*max(.0,-dot(VIEW,LIGHT));
		SPECULAR_LIGHT += radiance * rim * (.012+.091*sheen) * vec3(1.,.79,.65);
		if (female) {
			// Transmitted light softens the wisps in front of the temples.
			float transmit = scatter * max(.0, -dot(VIEW, LIGHT));
			DIFFUSE_LIGHT += radiance * transmit * (.15+.34*sheen) * vec3(1.,.78,.6);
			// A second, warmer highlight along the curved locks.
			float highlight = pow(max(.0,1.0-(th-.13)*(th-.13)),29.);
			SPECULAR_LIGHT += radiance * highlight * sheen * .16 * vec3(1.,.692,.469) * ndotl;
			SPECULAR_LIGHT += radiance * rim * rim * (.035+.098*sheen) * vec3(1.,.75,.71);
		}
	}
}
