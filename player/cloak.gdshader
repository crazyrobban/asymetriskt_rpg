shader_type spatial;
render_mode cull_disabled;

// The simulation grid runs from the left shoulder to the right hem corner.
uniform vec3 points[63];
uniform bool ranger = false;
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform vec3 wool : source_color = vec3(0.514, 0.282, 0.176);
uniform vec3 leather : source_color = vec3(0.34, 0.19, 0.12);
uniform vec3 thread : source_color = vec3(0.78, 0.54, 0.27);

void vertex() {
	vec2 grid = UV * vec2(6.0, 8.0);
	ivec2 cell = min(ivec2(grid), ivec2(5, 7));
	vec2 f = grid - vec2(cell);
	int i = cell.y * 7 + cell.x;
	vec3 top = mix(points[i], points[i+1], f.x);
	vec3 bottom = mix(points[i+7], points[i+8], f.x);
	vec3 across = mix(points[i+1]-points[i], points[i+8]-points[i+7], f.y);
	vec3 outward = normalize(cross(bottom-top, across));
	// Preserve the low-poly folds between particles, including on the underside.
	float fold = cos(UV.x * TAU * 5.0) * (0.012 + 0.006 * UV.y);
	float pleat = smoothstep(0.0, 0.16, UV.y);
	VERTEX = mix(top, bottom, f.y) + outward * fold * pleat;
	if (ranger) {
		float slope = -sin(UV.x * TAU * 5.) * TAU * 5. * (.012 + .006 * UV.y) * pleat / 6.;
		NORMAL = normalize(cross(bottom-top, across+outward*slope));
	}
}

// Embroidered split feather, shared with the stamped cuirass.
float feather(vec2 p, float aa) {
	p.x = abs(p.x);
	float stem = max(p.x-.008, abs(p.y-.01)-.164);
	float tip = (p.x+abs(p.y+.195))-.022;
	float d = min(stem, tip);
	for (int i=0; i<4; i++) {
		float h = p.y+.04-float(i)*.054;
		float x = p.x-.018;
		float bar = abs(h+.86*x)-.014;
		d = min(d, max(bar, max(-x, x-.092+.016*abs(float(i)-1.))));
	}
	return 1.0-smoothstep(-aa,aa,d);
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (ranger) {
		n = normalize(NORMAL);
	}
	NORMAL = dot(n, VIEW) > 0.0 ? n : -n;
	float edge = min(UV.x, 1.0 - UV.x);
	float hem = min(1.0 - UV.y, edge * 0.68);
	float seam = abs(hem - 0.042);
	float aa = max(fwidth(hem), 0.0001);
	vec3 tint = wool;
	if (ranger) {
		tint = OUTPUT_IS_SRGB ? vec3(.103,.222,.212) : vec3(.0105,.0404,.037);
		vec2 uv = UV * vec2(.64, 1.);
		float grain = texture(weave,uv*8.).r - .5;
		float wear = texture(weave,uv*2.7).b - .5;
		float stitch = feather(uv-vec2(.32,.43),aa);
		float frame = abs(abs(uv.x-.32) + .75 * abs(uv.y-.409) - .203);
		stitch += .75 * (1.-smoothstep(.002-aa,.002+aa,frame));
		tint = mix(tint,thread,clamp(stitch*.89,0.,1.));
		tint *= .90 + .083*cos(UV.x*TAU*5.) + grain*.35 + wear*.24;
		tint *= .55 + .45*smoothstep(.0,.19,UV.y);
		float braid = abs(hem-.057);
		tint = mix(tint,leather,1.-smoothstep(.004-aa,.004+aa,braid));
	}
	vec3 fabric = mix(leather, tint, smoothstep(0.017-aa, 0.017+aa, hem));
	ALBEDO = mix(fabric, thread, 1.0 - smoothstep(0.005-aa, 0.005+aa, seam));
	ROUGHNESS = 0.94;
}
