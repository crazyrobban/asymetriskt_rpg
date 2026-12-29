shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

// Same landmarks as the portrait bake. Both tracks move with the skin
// under the lid, including the blink and the tightening of the cheeks.
uniform float left_drop = 0.0;
uniform float right_drop = 0.0;

void fragment() {
	vec2 p = (UV2-vec2(0.5, 1.685))*1000.;
	float side = step(0., p.x);
	float fall = mix(left_drop, right_drop, side);
	float down = -p.y-6.;
	float end = fall*49.;
	float path = 31.+side*5.+.118*down+1.52*sin(.092*down+1.9*side);
	float x = abs(p.x)-path;
	float start = smoothstep(-1.,4.,down);
	float front = smoothstep(.62,.76,COLOR.g);
	float width = max(.26, .47*fwidth(x));
	float stream = (1.-smoothstep(.64,1.56+width,abs(x))) * (1.-smoothstep(end,end+1.,down));
	float light = (1.-smoothstep(.12,.53+width,abs(x+.67))) * stream;
	vec2 d = vec2(x, .66*(down-end));
	float drop = 1.-smoothstep(1.09,2.+width,length(d));
	float glint = (1.-smoothstep(.22,.91+width,length(d+vec2(.48,.75)))) * drop;
	float wet = front*start*smoothstep(0.,.04,fall)*(1.-smoothstep(.91,1.,fall));
	vec2 socket = vec2(abs(p.x)-30.,down-4.)/vec2(15.,6.);
	float red = exp(-dot(socket,socket)) * start * front;
	ALBEDO = mix(vec3(.32,.048,.036),vec3(.86,.95,1.), clamp(1.33*light+1.83*glint+.22*drop,0.,1.));
	ALPHA = clamp(.22*red+wet*(.16*stream+.29*light+.166*drop+.44*glint),0.,.9);
}
