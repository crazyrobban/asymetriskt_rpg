shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
#include "res://player/skin/palette.gdshaderinc"

// The whole inn shares one draw. Each wick keeps an independent flicker phase.
varying flat vec3 candle;

void vertex() {
	candle = INSTANCE_CUSTOM.xyz;
	vec4 origin = MODELVIEW_MATRIX * vec4(0.,0.,0.,1.);
	float scale = length(MODEL_MATRIX[0].xyz);
	vec3 offset = VERTEX*scale;
	if (candle.y > 1.5) {
		float age = fract(TIME*(.39+candle.z*.46)+candle.x);
		offset.xy += vec2(.147*sin(candle.x*21.+age*4.)+.18*age,age*.99);
		candle.z = age;
	}
	POSITION = PROJECTION_MATRIX*(origin+vec4(offset,0.));
}

void fragment() {
	vec2 p = vec2(UV.x-.5,.5-UV.y);
	float a = candle.x*41.;
	float flicker = sin(TIME*6.6+a)+.41*sin(TIME*17.9+a*2.)+.26*sin(TIME*1.8+a);
	float heat = .92+.079*flicker;
	if (candle.y > 1.5) {
		float fade = (1.-candle.z)*smoothstep(0.,.09,candle.z);
		float spark = exp(-40.*dot(p*vec2(1.7,.67),p*vec2(1.7,.67)));
		ALBEDO = albedo_from_swatch(vec3(1.,.51,.13));
		ALPHA = spark*fade;
	} else {
		bool fire = candle.y > .5;
		float y = (p.y+.065)*6.0;
		float h = y/(.99+flicker*(fire ? .42 : .115));
		float reach = smoothstep(-.02, .31, h)*(1.-smoothstep(.42,1.08,h));
		float ripple = sin(h*4.-TIME*7.+a*.42);
		float drift = (fire ? .036 : .011)*flicker*h*h;
		float x = p.x-drift-(fire ? .017 : .003)*ripple*h;
		float radius = (.017+.029*reach)*(1.-smoothstep(.44,1.08,h));
		if (fire) radius *= 1.45+.32*sin(h*7.3+a+TIME*4.3);
		float edge = max(.002,fwidth(p.x));
		float shape = 1.-smoothstep(radius-edge,radius+edge,abs(x));
		shape *= smoothstep(-.045,.077,h)*(1.-smoothstep(.75,1.11,h));
		float core = smoothstep(.001,.036,radius-abs(x))*(1.-smoothstep(.37,.84,h));
		float haze = dot(p,p);
		float halo = .66*exp(-haze*126.)+.31*exp(-haze*26.);
		vec3 light = mix(vec3(1.,.45,.065),vec3(1.,.988,.76),core)*shape;
		light += vec3(1.,.365,.044)*halo*(fire ? .45 : .59);
		ALBEDO = albedo_from_swatch(light*heat);
		ALPHA = 1.;
	}
}
