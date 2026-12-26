// A moving front shared by the whole valley, plus a local eddy per plant.
vec2 wind_at(vec2 root, float phase, float t) {
	float front = dot(root, vec2(0.37, 0.19)) - t * 1.65;
	float gust = sin(front + 0.7 * sin(root.y * 0.51 - t * 0.81));
	float ripple = sin(dot(root, vec2(-0.57, 0.89)) + phase + t * 3.2);
	return vec2(0.90, 0.43) * (0.32 + 0.54 * gust + 0.19 * ripple)
		+ vec2(-0.43, 0.90) * (0.19 * sin(phase + t * 1.92) + 0.08 * ripple);
}
