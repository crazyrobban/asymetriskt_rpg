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
			float edge_root = 1.-smoothstep(.0,.185,t);
			float filament = .11*cos(2.4*band-.5*flow)+.078*sin(4.29*band+flow);
			value = mix(.83,value,.62) + filament*detail;
			root = mix(root,1.12,.59)*1.077;
			sheen *= 1.04-.21*edge_root-.18*value;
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
	float lobe = pow(max(.0,1.0-th*th),7.3);
	vec3 radiance = LIGHT_COLOR * (ATTENUATION/PI);
	DIFFUSE_LIGHT += radiance * (.784*ndotl+.174*scatter);
	SPECULAR_LIGHT += radiance * lobe * sheen * .108 * (ndotl+.205);
	if (layered) {
		float grazing = 1.-clamp(dot(NORMAL,VIEW),.0,1.);
		float rim = grazing*grazing*max(.0,-dot(VIEW,LIGHT));
		SPECULAR_LIGHT += radiance * rim * (.012+.091*sheen) * vec3(1.,.79,.65);
		if (female) {
			// A second, warmer highlight along the curved locks.
			float highlight = pow(max(.0,1.0-(th-.11)*(th-.11)),17.);
			SPECULAR_LIGHT += radiance * highlight * sheen * .224 * vec3(1.,.77,.67) * ndotl;
			SPECULAR_LIGHT += radiance * rim * rim * (.037+.106*sheen) * vec3(1.,.75,.71);
		}
	}
}
