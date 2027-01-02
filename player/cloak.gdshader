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
varying float hem_height;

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
	// A worn selvedge and two shallow nicks. Resample towards the top
	// at the hem so the simulated anchors and shadow stay in agreement.
	vec2 grid = UV * vec2(float(LAST_X),float(LAST_Y));
	float notch = max(.0,1.-31.*abs(UV.x-.28)) + .66*max(.0,1.-46.*abs(UV.x-.79));
	float hem = .003 + .0021*sin(UV.x*117.) + .0009*sin(UV.x*28.) + .012*notch;
	if (wear_grade == 2) {
		hem = .0008;
	} else if (wear_grade == 1) {
		hem = .018 + .084*notch + .009*sin(115.*UV.x) + .008*sin(171.*UV.x) +
				.037*max(.0,1.-24.*abs(UV.x-.49));
	}
	grid.y -= float(LAST_Y) * smoothstep(.93,1.,UV.y)*hem;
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
	hem_height = VERTEX.y;
	float derivative = -sin(phase)*amp*TAU*7./float(LAST_X);
	NORMAL = normalize(cross(down,across+n*derivative));
	fold_shadow = .93 + .07*cos(phase);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW) < 0.) {
		n = -n;
	}
	// Work in the cloth's flat cutting pattern. The nap, seams and the
	// darning follow a fold through both faces and every wind direction.
	vec2 uv = UV * vec2(.64,1.);
	float edge = min(uv.x,.64-uv.x);
	float distance_in = min(edge,1.-uv.y);
	float along = edge < 1.-uv.y ? uv.y : uv.x;
	float aa = max(.00027,.47*max(length(dFdx(uv)),length(dFdy(uv))));
	vec3 grain = texture(relief,uv*14.2).rgb - .5;
	vec3 wear = texture(relief,uv*3.1).rgb - .5;
	vec4 fray = texture(patina,uv*2.7).rgba - .5;
	float detail = 1.-smoothstep(.0012,.004,aa);
	vec3 pigment = swatch(wool.rgb);
	vec3 binding = swatch(lining_dye.rgb);
	vec3 thread = swatch(edging.rgb);
	vec3 cotton = swatch(thread_dye.rgb);
	// A small, flat embroidered device high between the shoulders.
	// Keep the bottom clear for the worn hem and a repaired tear.
	vec2 p = (uv - vec2(.32,.33) + wear.rg*.002) * 1.53;
	float badge = custom_dye ? 0. : clamp(insignia(p,aa*1.53),0.,1.);
	float binding_edge = distance_in+.002*wear.b;
	float bound = 1.-smoothstep(.029-aa,.029+aa,binding_edge);
	vec3 cloth = mix(pigment,binding,bound*.84);
	if (family == 4 && !custom_dye) {
		cloth = mix(cloth,swatch(plate.rgb),1.-smoothstep(.155-aa,.155+aa,length(p)));
	}
	float run = mix(.46,smoothstep(-.4,.15,sin(863.*along)),detail);
	float seam = rule(binding_edge-.024,.00087,aa)*run;
	float piping = rule(binding_edge-.011,.0022,aa);
	float pulled = smoothstep(.02,.24,fray.b-.36*grain.g);
	float trim = clamp(seam + .61*piping,0.,1.);
	cloth = mix(cloth,cotton,trim*(.87-.34*pulled));
	float yarn = sin(944.*uv.x+181.*uv.y);
	float embroidery = badge*clamp(.83-.39*pulled+.088*yarn*detail,.0,1.);
	cloth = mix(cloth,thread,embroidery);
	// A few lengths of diagonal whipstitch across a mended split.
	float join = uv.x-.124 + .173*(uv.y-.86) + .002*wear.r;
	float split = wear_grade == 2 ? .0 : 1.-smoothstep(.048,.054,abs(uv.y-.865));
	float darn = rule(join,.010,aa)*rule(sin(723.*(uv.y+.42*join)),.49,aa*470.);
	cloth *= 1.-.52*split*rule(join,.003,aa);
	cloth = mix(cloth,cotton,split*darn*detail);
	float twill = sin(2031.*(uv.x+uv.y))*sin(1765.*(uv.x-uv.y));
	float fibre = .97 + .41*grain.r + .39*wear.b + .087*twill*detail;
	fibre += .21*fray.b - .92*max(.0,-fray.a);
	fibre *= 1.-.34*rule(binding_edge-.031,.0018,aa);
	fibre *= fold_shadow*(.58+.42*smoothstep(.03,.19,UV.y));
	float mud = smoothstep(.69,1.02,uv.y + .17*wear.b + .11*fray.b);
	if (wear_grade == 2) {
		fibre = mix(fibre,fold_shadow,.43) * 1.055;
		mud = 0.;
	} else if (wear_grade == 1) {
		float tear = abs(uv.x-.477+.33*(uv.y-.708)+.001*grain.g);
		float frayed = rule(tear,.009,aa) * (1.-smoothstep(.096,.117,abs(uv.y-.708)));
		float wear_map = smoothstep(.0,.25,wear.r+.59*fray.b-.3*grain.g);
		cloth = mix(cloth,vec3(.49,.395,.267),wear_map*.38+.49*frayed);
		fibre *= .86-.74*frayed*rule(tear,.003,aa)+.23*wear.g;
		mud = smoothstep(.46,1.0,uv.y + .21*wear.g + .22*fray.b);
	}
	cloth = mix(cloth,vec3(.18,.131,.086),mud*(.27+.63*pulled));
	NORMAL = normalize(n+.114*grain);
	ALBEDO = albedo_from_swatch(clamp(cloth*fibre,vec3(.01),vec3(.97)));
	ROUGHNESS = .91-.14*embroidery;
	SPECULAR = .21+.12*embroidery;
	float film = max(rain_film(mat3(INV_VIEW_MATRIX) * NORMAL, grain.r), leg_film(hem_height, grain.r));
	ALBEDO *= 1. - .32 * film;
	ROUGHNESS -= .56 * film;
	SPECULAR += .27 * film;
}
