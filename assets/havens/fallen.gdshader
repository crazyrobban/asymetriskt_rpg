shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://player/skin/palette.gdshaderinc"

uniform sampler2D face_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform bool stains = true;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

void fragment() {
	vec3 colour = COLOR.rgb;
	int k = int(round(255.*COLOR.a));
	vec2 local = rest.xz + rest.y*vec2(.31,.53);
	vec3 grain = texture(fibres,UV * 3.3).rgb - .5;
	float wash = texture(patina,local*.72).r-.5;
	float pits = texture(patina,local*5.).r-.5;
	bool metal = k==6 || k==42;
	bool face = k==41;
	if (face) {
		vec2 atlas = (UV*2048.0-vec2(1280.0,416.0))/vec2(768.0,1280.0);
		vec2 edge = min(atlas, vec2(1.)-atlas);
		float mask = smoothstep(.001,.043,min(edge.x,edge.y));
		vec3 sample_color = swatch(texture(face_map,atlas).rgb);
		colour *= mix(vec3(1.),clamp(sample_color/vec3(.857,.682,.563),vec3(.27),vec3(1.48)),.83*mask);
	}
	if (k==42) {
		vec2 p = UV*vec2(104.,86.);
		float aa = 1.-smoothstep(.17,.85,length(fwidth(p)));
		float links = abs(length(fract(p)-.5)-.36);
		colour *= mix(.64,.94-.62*smoothstep(.04,.137,links),aa);
	}
	if (k==43) {
		colour *= .73+.49*grain.r+.26*grain.b;
	}
	float soil = smoothstep(-.21,.17,wash+.39*pits+.19*grain.g);
	colour = mix(colour,vec3(.25,.195,.143),soil*(face ? .12 : .32));
	colour *= 1.+.312*grain.b+.27*pits;
	float damp = 0.;
	if (stains) {
		vec2 wound = vec2(-.036,.351);
		if (rest.z < -.21) wound = vec2(.11,-.379);
		float variant = fract(dot(MODEL_MATRIX[3].xz, vec2(.37,.101)));
		if (variant > .52) wound.x += .093;
		if (variant > .31 && wound.y < 0.) wound.y = -4.;
		float gap = length((rest.xz-wound)*vec2(.91,.74));
		damp = 1.-smoothstep(.033,.15,gap + .117*wash + .083*pits + .035*grain.r);
		colour *= mix(vec3(1.), vec3(.82,.18,.15), damp);
	}
	ALBEDO = albedo_from_swatch(colour * mix(.288,1.,UV2.x));
	ROUGHNESS = clamp(.82-.24*float(metal)-.15*grain.r-.21*damp,.33,1.);
	METALLIC = metal ? .48 : 0.;
	SPECULAR = metal ? .47 : .28;
}
