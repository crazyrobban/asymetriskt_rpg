shader_type canvas_item;
render_mode unshaded;

// The terrain texture is the same grid as collision. Elevation is stored
// in grid units. North is up and each texel covers two metres.
uniform sampler2D cover : filter_linear, repeat_disable;
uniform sampler2D paper : filter_linear_mipmap, repeat_enable;
uniform float stride_m = 2.0;
uniform float north;

void fragment() {
	vec2 step_uv = TEXTURE_PIXEL_SIZE;
	vec2 metres = (UV / step_uv - .5) * stride_m + vec2(0., north);
	float h = texture(TEXTURE, UV).r * stride_m;
	float dx = texture(TEXTURE, UV + vec2(step_uv.x,0.)).r - texture(TEXTURE, UV - vec2(step_uv.x,0.)).r;
	float dz = texture(TEXTURE, UV + vec2(0.,step_uv.y)).r - texture(TEXTURE, UV - vec2(0.,step_uv.y)).r;
	// Raking light from the northwest makes the passes legible at a glance.
	vec3 n = normalize(vec3(-dx,2.,-dz));
	float sun = dot(n,vec3(-.57,.51,-.64));
	vec2 habitat = texture(cover, UV).rg;
	float grain = texture(paper, metres*.013).r;
	float freckles = texture(paper, metres*.039).r;
	float crowns = smoothstep(.3,.72,habitat.x + (grain-.5)*.54) * (1.-smoothstep(14.,26.,h));
	float rock = max(smoothstep(13.,38.,h), smoothstep(.07,.53,1.-n.y));
	vec3 meadow = mix(vec3(.702,.626,.414), vec3(.816,.758,.537), grain);
	vec3 trees = mix(vec3(.201,.307,.234),vec3(.409,.511,.327),freckles);
	vec3 ink = mix(meadow,trees,crowns);
	float rows = smoothstep(-.4,.4, sin(metres.x*.65+metres.y*.31));
	vec3 crop = mix(vec3(.739,.509,.242),vec3(.924,.739,.376),rows);
	ink = mix(ink,crop,clamp(habitat.y,0.,1.));
	ink = mix(ink,vec3(.711,.554,.408),clamp(-habitat.y,0.,1.));
	vec3 peaks = mix(vec3(.437,.415,.342),vec3(.871,.857,.795),smoothstep(29.,92.,h));
	ink = mix(ink,peaks,rock);
	ink *= .705 + .51 * sun + .105 * freckles;
	// Fine engraved contours with a heavier line every 20 metres.
	float band = abs(fract((h+.26)/5.)-.5);
	float contour = 1.-smoothstep(.015,.095,band);
	float weight = mod(floor((h+.26)/5.),4.) < 1. ? .28 : .13;
	ink *= 1.-weight*contour*smoothstep(.04,.31,length(vec2(dx,dz)));
	float hatch = smoothstep(.29,.97,sin(dot(metres,vec2(.714,-1.23))+.8*grain));
	ink *= 1.-.134*hatch*(1.-smoothstep(.05,.4,sun));
	COLOR = vec4(ink,1.);
}
