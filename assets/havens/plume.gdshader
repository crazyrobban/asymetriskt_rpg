shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// Each instance is a rotating eddy. The column bends downwind in world
// space, even if the fire or its building was mirrored on this seed.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float height = 11.0;
uniform float width = 1.0;
uniform float pace = .142;
uniform vec4 smoke : source_color = vec4(.19,.16,.17,.46);
varying vec3 eddy;
varying float strength;

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.y;
	float u = fract(TIME * pace + phase);
	vec3 origin = MODEL_MATRIX[3].xyz;
	float r = width * (.72 + u*2.7 + seed*.51);
	float angle = seed*26.73 + u * (1.21 - 3.2*seed);
	float bend = height*u*u*.36;
	vec2 wander = vec2(cos(angle),sin(angle)) * (r*.188);
	vec3 centre = origin + vec3(wander.x + bend, height*u, wander.y - .39*bend);
	vec2 axes = VERTEX.xy * r;
	VERTEX = centre + INV_VIEW_MATRIX[0].xyz * axes.x + INV_VIEW_MATRIX[1].xyz * axes.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX,1.);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(VERTEX,1.)).xyz;
	eddy = vec3(angle, phase, seed);
	strength = smoothstep(0., .14, u) * (1.-smoothstep(.41,1.,u));
}

void fragment() {
	vec2 uv = UV - .5;
	float s = sin(eddy.x), c = cos(eddy.x);
	vec2 offset = mat2(vec2(c,s),vec2(-s,c))*uv;
	vec2 at = offset*.37 + eddy.yz + vec2(0.,TIME * pace * .1);
	float density = .67*texture(clouds,at).x + .33*texture(clouds,at*2.41).x;
	float fog = 1.-smoothstep(.06,.48,length(uv) + (density-.5)*.51);
	ALBEDO = smoke.rgb * (.65 + density * .74);
	ALPHA = fog * min(1.,(1.02 - density)*1.8) * strength * smoke.a;
}
