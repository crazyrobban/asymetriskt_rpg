#include "res://levels/world/wind.gdshaderinc"

void wave_flag(inout vec3 vertex, inout vec3 normal, vec2 uv, vec2 anchor, float phase) {
	vec2 gust = wind_at(anchor, phase, TIME);
	// The seam has zero displacement. A gust moves out to the free edge
	// before a faster, lower-amplitude flutter travels down the fabric.
	float v = uv.y;
	float wave = dot(anchor, vec2(.37,.19)) + .61*phase - TIME*2.08 + 3.8*v;
	float power = smoothstep(.06,1.,length(gust));
	float fold = uv.x * 17.4 + phase + TIME*2.64 - v*4.86 + .56*sin(wave);
	float tip = v*v;
	float rip = sin(fold) * (.064 + .092*power);
	float swell = (.108+.26*power) * (.62+.38*sin(wave));
	vertex.z += v*(rip + swell) + sin(v*3.14159)*.103;
	vertex.x += tip * (.33*gust.y+.08*cos(fold*1.6));
	vertex.y += tip*(.051*sin(fold)+.177*power+.043*sin(wave*2.1))
			+ abs(uv.x-.5)*.51*tip*tip;
	normal.x -= v * (.34+.42*power)*cos(fold);
	normal.y += v * (.11*sin(wave)+.08*cos(fold));
}
