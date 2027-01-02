shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://player/skin/palette.gdshaderinc"

// One batch per fire, from the buried blue foot of the flame to the
// sparks. The socket in the grate can be rotated to any compass bearing.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform bool carried = false;
uniform bool wild = false;
uniform vec3 trail = vec3(0.);
varying flat vec3 state;
varying flat float flicker;
varying flat float smoke_density;

void vertex() {
	float seed = INSTANCE_CUSTOM.x;
	float variation = INSTANCE_CUSTOM.y;
	bool smoke = INSTANCE_CUSTOM.z > 1.5;
	bool spark = INSTANCE_CUSTOM.z > 0.;
	bool ash = INSTANCE_CUSTOM.z > 2.5;
	smoke_density = ash ? 1.57 * INSTANCE_CUSTOM.a : 1.;
	float t = TIME + seed*35.1 + (carried ? 0. : dot(MODEL_MATRIX[3].xz, vec2(.37,.11)));
	flicker = sin(t*5.7) + .43*sin(14.2*t+.45) + .18*sin(22.8*t);
	vec3 origin = (MODELVIEW_MATRIX * vec4(0.,0.,0.,1.)).xyz;
	vec2 p = VERTEX.xy;
	float scale = length(MODEL_MATRIX[0].xyz);
	float life = 0.;
	if (smoke) {
		life = ash ? fract(TIME * .219 + seed) : fract(t*(.27+.11*variation)+seed);
		p *= ash ? .63 + 2.51 * life : 1.1 + 1.4 * life;
		p.y += ash ? .11 + 3.16 * life : .71 + 2.92 * life;
		vec3 gust = vec3(.91,.0,.43) * (life * life * 2.67 + .24 * sin(t*1.63) * life);
		if (ash) {
			gust.xz += life * vec2(.44*sin(TIME*1.17+seed),.31*sin(TIME*.71+variation));
		}
		origin += mat3(VIEW_MATRIX) * gust * scale;
	} else if (spark) {
		life = fract(t*(.37+.21*variation)+seed);
		p *= vec2(.078,.135) * (.64+.28*flicker);
		p += vec2(.38*sin(seed*101.+life*6.)+.61*life,.28+life*(1.9+variation));
	} else {
		p.y += .435;
		p *= vec2(1.,.98+.67*variation+.217*flicker);
		if (carried) {
			p.x *= .43 + .16*smoothstep(0., .9, p.y);
		}
		p.x += .093*p.y*p.y*flicker;
		if (wild) {
			p.y *= .86 + .32 * seed;
			origin += mat3(VIEW_MATRIX) * vec3(.38,0.,.17)*max(0.,p.y)*scale;
		}
	}
	state = vec3(seed,INSTANCE_CUSTOM.z,life);
	// A tilted hand rotates the wick, while convection still lifts the flame.
	vec3 up = (VIEW_MATRIX * vec4(0.,1.,0.,0.)).xyz;
	vec3 bend = (VIEW_MATRIX * vec4(trail,0.)).xyz * max(0.,p.y) * (spark ? 1. : .63);
	vec3 rise = mix(vec3(0.,1.,0.),up,.79);
	POSITION = PROJECTION_MATRIX*vec4(origin+(vec3(p.x,0.,0.)+p.y*rise+bend)*scale,1.);
}

void fragment() {
	vec2 p = vec2(UV.x-.5,1.-UV.y);
	if (state.y > 1.5) {
		vec2 q = p - vec2(0., .5);
		float noise = texture(clouds, q*.68 + vec2(state.x, state.z * -.54)).r;
		float edge = 1. - smoothstep(.08, .48, length(q) + (noise - .52) * .39);
		vec3 soot = mix(vec3(.107,.084,.072),vec3(.39,.36,.33),noise);
		if (state.y > 2.5) {
			soot = mix(vec3(.12,.115,.111),vec3(.68,.704,.73),noise + state.z*.23);
		}
		ALBEDO = albedo_from_swatch(soot);
		ALPHA = edge * smoothstep(.0,.24,state.z) * (1.-smoothstep(.41,1.,state.z)) * (.24 + noise*.42) * smoke_density;
	} else if (state.y > 0.) {
		vec2 d = vec2(p.x*1.77,p.y-.5);
		ALBEDO = albedo_from_swatch(vec3(1.34,.73,.11));
		ALPHA = exp(-24.*dot(d,d)) * smoothstep(0.,.16,state.z) * (1.-smoothstep(.42,1.,state.z));
	} else {
		float seed = state.x;
		float h = p.y;
		vec2 uv = vec2(p.x,h-TIME*.9);
		float noise = texture(clouds,uv*vec2(.31,.24)+seed).r - .49;
		float eddy = texture(clouds,uv*.59+vec2(seed,-TIME*.11)).r - .5;
		float x = p.x + .26*noise + .13*eddy + .117*h*sin(h*9.-TIME*5.+seed*18.);
		float radius = (.28+.13*flicker*.44)*(1.-h)+.124*noise+.15*eddy;
		float strength = 1. - smoothstep(radius-.13,radius+.017,abs(x));
		float energy = (1.-h) - abs(x) + noise*.51 + eddy*.39 - (wild ? .114 : 0.);
		vec3 hue = mix(vec3(1.,.22,.013),vec3(1.,.68,.077),smoothstep(.17,.61,energy));
		hue = mix(hue,vec3(1.,.996,.78),smoothstep(.61,.96,energy));
		ALBEDO = albedo_from_swatch(hue*(carried ? 1.04 : 1.2));
		ALPHA = strength*smoothstep(.021,.116,h)*(1.-smoothstep(.29,.98,h))*.79;
		if (wild) {
			ALPHA *= smoothstep(.0,.24,h+noise*.16);
		}
	}
}
