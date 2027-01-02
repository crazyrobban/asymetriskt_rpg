// Each wet patch gets a different impact time, centre and ring speed.
// The smooth radius fade hides cell borders at grazing angles.
float raindrop(vec2 spot) {
	vec2 cell = floor(spot);
	vec3 random = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	random += dot(random, random.yzx + 33.33);
	random = fract((random.xxy + random.yzz) * random.zyx);
	float dt = fract(random.y + TIME * (0.78 + 0.51 * random.x)) * 3.74;
	float distance_to_center = length(fract(spot) - 0.5 - (random.xz - 0.5) * 0.51);
	float line = 1.0 - smoothstep(0.0, 0.034, abs(distance_to_center - dt * 0.193));
	return line * (1.0 - smoothstep(0.04, 1.0, dt));
}
