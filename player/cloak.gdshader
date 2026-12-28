shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://player/skin/palette.gdshaderinc"
#include "res://player/armor/dyes.gdshaderinc"
#include "res://player/armor/crests.gdshaderinc"

// Same row-major seam-to-hem grid as ClothWeave. Evaluate a smooth
// interpolating patch and both derivatives for continuous lighting.
uniform vec3 points[143];
const int LAST_X = 10;
const int LAST_Y = 12;
varying float fold_shadow;

vec4 cubic(float t) {
	return vec4(0.,1.,0.,0.) + .5*t*(vec4(-1.,0.,1.,0.) +
			t*(vec4(2.,-5.,4.,-1.) + t*vec4(-1.,3.,-3.,1.)));
}

vec4 tangent(float t) {
	return .5*vec4(-1.,0.,1.,0.) + t*(vec4(2.,-5.,4.,-1.) + 1.5*t*vec4(-1.,3.,-3.,1.));
}

void sample_row(ivec2 cell, vec4 w, vec4 dw, out vec3 pos, out vec3 slope) {
	int start = clamp(cell.y, 0, LAST_Y) * (LAST_X+1);
	vec3 a = points[start+max(cell.x-1,0)];
	vec3 b = points[start+cell.x];
	vec3 c = points[start+cell.x+1];
	vec3 d = points[start+min(cell.x+2,LAST_X)];
	pos = a*w.x + b*w.y + c*w.z + d*w.w;
	slope = a*dw.x + b*dw.y + c*dw.z + d*dw.w;
}

void vertex() {
	vec2 grid = UV * vec2(float(LAST_X),float(LAST_Y));
	ivec2 cell = min(ivec2(grid),ivec2(LAST_X-1,LAST_Y-1));
	vec2 f = grid-vec2(cell);
	vec4 u = cubic(f.x);
	vec4 du = tangent(f.x);
	vec4 v = cubic(f.y);
	vec4 dv = tangent(f.y);
	vec3 a, b, c, d, da, db, dc, dd;
	sample_row(cell-ivec2(0,1),u,du,a,da);
	sample_row(cell,u,du,b,db);
	sample_row(cell+ivec2(0,1),u,du,c,dc);
	sample_row(cell+ivec2(0,2),u,du,d,dd);
	vec3 surface = a*v.x+b*v.y+c*v.z+d*v.w;
	vec3 across = da*v.x+db*v.y+dc*v.z+dd*v.w;
	vec3 down = a*dv.x+b*dv.y+c*dv.z+d*dv.w;
	vec3 n = normalize(cross(down,across));
	// Small gathers fill the space between the simulated pleats.
	// Compression and slope drive them, so they stop with the fabric.
	float pleat = smoothstep(.0,.13,UV.y);
	float compression = 1.-smoothstep(.032,.070,length(across));
	float phase = UV.x*TAU*7. + UV.y*1.36 + clamp(6.*across.z,-.46,.46);
	float amp = pleat*(.0045 + .003*UV.y + compression*.003);
	VERTEX = surface + amp*cos(phase)*n;
	float derivative = -sin(phase)*amp*TAU*7./float(LAST_X);
	NORMAL = normalize(cross(down,across+n*derivative));
	fold_shadow = .93 + .07*cos(phase);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW) < 0.) {
		n = -n;
	}
	vec2 uv = UV * vec2(.64,1.);
	float edge = min(uv.x,.64-uv.x);
	float distance_in = min(edge,1.-uv.y);
	float along = edge < 1.-uv.y ? uv.y : uv.x;
	float aa = max(.00027,.47*max(length(dFdx(uv)),length(dFdy(uv))));
	vec3 grain = texture(relief,uv*14.2).rgb - .5;
	vec3 wear = texture(relief,uv*3.1).rgb - .5;
	vec3 pigment = swatch(wool.rgb);
	vec3 binding = swatch(lining_dye.rgb);
	vec3 thread = swatch(edging.rgb);
	vec2 p = uv - vec2(.32,.43);
	float badge = clamp(insignia(p,aa),0.,1.);
	float frame = rule(distance_in-.017,.0024,aa) + rule(distance_in-.043,.0029,aa);
	float stitches = rule(distance_in-.0065,.0009,aa)*smoothstep(-.4,.15,sin(863.*along));
	float braid = scroll(vec2(along,distance_in-.030)*952.,aa*952.);
	float bound = 1.-smoothstep(.042-aa,.042+aa,distance_in);
	vec3 cloth = mix(pigment,binding,bound*.92);
	if (family == 4) {
		// Red-lacquer backing to the gold blossom.
		cloth = mix(cloth,swatch(plate.rgb),1.-smoothstep(.155-aa,.155+aa,length(p)));
	} else if (family == 7) {
		vec2 repeat_uv = fract(vec2(p.x+p.y,p.x-p.y)/.063+.5)-.5;
		float dots = rule(length(repeat_uv),.024,aa/.063);
		cloth += vec3(.07,.04,.055)*dots;
	}
	float detail = 1.-smoothstep(.0012,.004,aa);
	float wire = clamp(max(badge,frame+braid*.9+stitches*detail),0.,1.);
	float silk = sin(2031.*(uv.x+uv.y))*sin(1765.*(uv.x-uv.y));
	float fibre = .97 + .41*grain.r + .36*wear.b + .08*silk*detail;
	vec3 base = mix(cloth,thread,wire*.94);
	base *= fibre*fold_shadow*(.57+.43*smoothstep(.0,.19,UV.y));
	base *= 1.-.27*rule(distance_in-.049,.0022,aa);
	NORMAL = normalize(n+.105*grain);
	ALBEDO = albedo_from_swatch(clamp(base,vec3(.01),vec3(.995)));
	ROUGHNESS = .91-.38*wire;
	METALLIC = .29*wire;
	SPECULAR = .21+.25*wire;
}
