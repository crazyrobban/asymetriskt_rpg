shader_type spatial;
varying vec2 world;

void vertex() {
	world = VERTEX.xz;
}

void fragment() {
	float t = TIME * 1.5;
	float v = sin(world.y*13.0 + 1.8*sin(world.x*1.7 - t) + t);
	float wave = sin(world.y*6.3 - t + 0.8*sin(world.x*1.1 - t));
	float foam = smoothstep(3.55,4.27,abs(UV.y) + 0.17*v);
	float sparkle = smoothstep(1.66,1.98,v+wave);
	vec3 water = mix(vec3(0.075,0.40,0.47),vec3(0.26,0.66,0.63),abs(UV.y)*0.22+wave*0.1);
	ALBEDO = mix(water, vec3(0.84,0.96,0.90), foam * 0.76 + sparkle * 0.65);
	ROUGHNESS = 0.36;
	SPECULAR = 0.2;
}
