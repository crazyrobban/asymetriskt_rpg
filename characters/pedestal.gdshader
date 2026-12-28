shader_type spatial;
render_mode unshaded;

// The preview has no world floor. Project a soft contact shadow from the
// heel and ball of each foot so it follows the actual pose and turn angle.
uniform vec4 left_sole;
uniform vec4 right_sole;
uniform vec2 left_lift;
uniform vec2 right_lift;
varying vec3 position;

void vertex() {
	position = VERTEX;
}

float contact(vec4 foot, vec2 lift) {
	vec2 edge = foot.zw - foot.xy;
	vec2 p = position.xz - foot.xy;
	float along = clamp(dot(p,edge)/max(.0001,dot(edge,edge)),0.,1.);
	p -= along*edge;
	// As the foot rolls forward, soften the heel independently of the toe.
	float air = smoothstep(.0,.13,mix(lift.x,lift.y,along));
	float d = dot(p,p) * (1.-.53*air);
	return (.52*exp(-d*468.) + .27*exp(-d*116.)) * (1.-.87*air);
}

void fragment() {
	float r = length(position.xz);
	float h = position.y-.04;
	float grain = fract(sin(dot(position.xz,vec2(2353.4,5732.1)))*3262.12);
	float shade = contact(left_sole,left_lift) + contact(right_sole,right_lift);
	vec3 slate = mix(vec3(.135,.149,.174),vec3(.242,.264,.307),smoothstep(.0,.54,r));
	slate *= (1.0-clamp(shade,.0,.98))*(.964+grain*.072);
	slate *= 1.-.52*smoothstep(.467,.49,r);
	float x = position.x;
	float glint = exp(-79.*pow(abs(x+.03),2.))+.97*exp(-526.*pow(abs(x-.43),2.));
	vec3 edge = vec3(.064,.073,.097)*(.79+1.4*glint);
	vec3 brass = mix(vec3(.54,.308,.104),vec3(1.,.79,.432),min(1.,.16+glint));
	slate += exp(-abs(r-.48)*684.)*brass*.68;
	float band = 1.-smoothstep(.006,.010,abs(h+.031));
	vec3 metal = mix(edge,brass,band);
	metal += vec3(.48,.33,.13)*exp(-abs(h+.034)*506.);
	metal += vec3(.38,.34,.29)*exp(-abs(h+.016)*413.);
	vec3 color = mix(metal,slate,smoothstep(-.003,0.,h));
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
}
