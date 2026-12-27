shader_type spatial;
render_mode unshaded;

void vertex() {
	float t = TIME * 6.0;
	float tip = smoothstep(0.2, 1.35, VERTEX.y);
	VERTEX.x += tip * 0.13 * sin(t + VERTEX.z * 11.0);
	VERTEX.y *= 1.0 + tip * 0.16 * sin(1.7 * t + VERTEX.x * 9.0);
}

void fragment() {
	ALBEDO = COLOR.rgb * 1.5;
}
