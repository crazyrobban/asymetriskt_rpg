shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying float alpha;
varying vec3 shade;

void vertex() {
	float t = TIME + INSTANCE_CUSTOM.x * 91.;
	float seed = INSTANCE_CUSTOM.y;
	float a = fract(t * (.044 + seed*.074));
	float turn = t * (1.7 + seed * 1.4);
	vec3 origin = MODEL_MATRIX[3].xyz;
	origin.y += 14.*(1.-a) + .4*sin(turn);
	origin.x += a*13. + 2.45*sin(t*.65);
	origin.z += cos(t*.52)*1.27-a*6.4;
	float f = INSTANCE_CUSTOM.z;
	float r = (.013 + seed*.026) * (.65 + sin(turn)*.34);
	vec2 local = mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn))) * VERTEX.xy;
	POSITION = PROJECTION_MATRIX*(VIEW_MATRIX*vec4(origin,1.)+vec4(local*vec2(r,r*.54),0.,0.));
	float distance = length(CAMERA_POSITION_WORLD-origin);
	alpha = .63*smoothstep(.03,.24,a)*(1.-smoothstep(.82,1.,a));
	alpha *= (1.-smoothstep(17.,31.,distance)) * smoothstep(.47,1.56,distance);
	shade = mix(vec3(.135,.122,.114),vec3(.92,.9,.82),step(.51,f));
}

void fragment() {
	ALBEDO = shade;
	ALPHA = alpha * (1. - smoothstep(.18,.55,length(UV-.5)));
}
