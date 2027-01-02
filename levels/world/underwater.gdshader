shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float depth = 0.0;

void fragment() {
	vec2 p = SCREEN_UV;
	float wave = sin(21.0*p.y + TIME*1.6 + sin(p.x*11.7 + TIME));
	float drift = sin(17.7*p.x + TIME*1.37 + sin(p.y*23. + TIME*.82));
	vec2 inset = min(p,1.-p);
	float mask = smoothstep(0., .05, min(inset.x, inset.y));
	vec2 uv = p + vec2(wave, drift)*vec2(.0021,.0026)*mask;
	vec3 scene = texture(frame,uv).rgb;
	vec3 tint = scene * vec3(.32,.68,.85);
	float silt = clamp(.20 + depth*.25 + .16*p.y + .12*dot(p-.5,p-.5),.17,.72);
	tint = mix(tint, vec3(.032,.225,.327),silt);
	float caustic = pow(max(.0, wave*drift), 3.);
	float shafts = sin(17.*p.x - 4.8*p.y + .31*drift + TIME*.45)
			+ .64*sin(42.*p.x - 12.*p.y + .51*wave - TIME*.67);
	float rays = smoothstep(.44,1.52,shafts) * (1.-p.y) * (.44+.56*depth);
	tint += vec3(.014,.046,.048)*caustic*(1.-p.y) + vec3(.018,.075,.09)*rays;
	COLOR = vec4(tint,1.);
}
