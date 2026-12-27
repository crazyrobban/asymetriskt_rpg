shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://player/skin/palette.gdshaderinc"

// The shared seamless micro-relief is sampled at hide, dye and fibre scales.
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform int lining = 0;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

vec3 dye(int kind) {
	switch (kind) {
		case 0: return vec3(.426,.202,.107); // saddle hide
		case 1: return vec3(.285,.11,.083);  // oxblood
		case 2: return vec3(.236,.137,.096); // dark bark
		case 3: return vec3(.638,.37,.183);
		case 4: return vec3(.087,.047,.035);
		case 5: return vec3(.875,.64,.313);  // chased brass
		case 6: return vec3(.55,.321,.135);
		case 7: return vec3(.102,.242,.226); // wool
		case 8: return vec3(.055,.122,.127);
		case 9: return vec3(.702,.514,.307);
		case 10: return vec3(.22,.235,.243);
		default: return vec3(.144,.29,.269);
	}
}

float rule(float d, float half_width, float aa) {
	return 1.0-smoothstep(half_width-aa, half_width+aa, abs(d));
}

void fragment() {
	// Pattern UV and distance to each cut edge are measured in mm.
	// Lining UVs come from the source meshes and survive skinning.
	vec2 p = UV;
	vec2 edges = UV2;
	int style = int(round(COLOR.a*255.0));
	if (lining > 0) {
		p = UV*1875.0;
		edges = vec2(80.);
		style = lining == 1 ? 7 : 2;
		if (lining == 2) {
			style = UV2.y>.974 ? 1 : 2;
		} else if (lining >= 4) {
			p = 1000.*vec2(rest.x+.67*rest.z,rest.y+.28*rest.z);
			style = lining == 4 ? 2 : (lining == 5 ? 1 : (lining == 6 ? 3 : 4));
		}
	}
	int kind = style % 16;
	bool alloy = kind == 5 || kind == 6 || kind == 10;
	bool cloth = kind == 7 || kind == 8 || kind == 11;
	vec3 ink = dye(kind);
	vec3 grain = texture(relief,p/75.).rgb-.5;
	vec3 wear = texture(relief,p/256.).rgb-.5;
	vec3 mottling = texture(relief,p/510.).rgb-.5;
	float scale = max(length(dFdx(p)),length(dFdy(p)));
	float aa = clamp(.45*scale,.24,2.4);
	float close = 1.-smoothstep(.85,4.2,scale);
	float relief_amount = .3;
	float rough = .52;
	float metal = 0.;
	float d = min(edges.x,edges.y);
	float t = edges.x < edges.y ? p.y : p.x;
	float finish = .95 + .27*grain.r + .21*wear.b + .205*mottling.g;
	if (alloy) {
		finish = 1.+.32*grain.r+.65*wear.b;
		rough = .27;
		metal = .44;
		relief_amount = .135;
	} else if (lining == 2) {
		// Dark flexible twill between the reinforced thigh and knee plates.
		float seam = abs(UV2.x-.5)-.119;
		float joint = 1.-smoothstep(.0,.13,abs(UV2.y-.53));
		float folds = sin(UV2.y*276.+UV2.x*172.+5.*wear.g);
		ink = mix(vec3(.157,.129,.117),vec3(.195,.146,.11),smoothstep(.66,.93,UV2.y));
		finish += .105*joint*folds-.21*rule(seam*1000.,1.6,aa);
		rough = .86;
	} else if (cloth) {
		float nap = sin(6.7*(p.x+p.y))*sin(6.7*(p.x-p.y));
		finish += .077*nap*close;
		rough = .84;
		if (lining == 1) {
			// Quilted gambeson under the overlapping shoulder lames.
			vec2 stitch = abs(fract(vec2(p.x+p.y,p.x-p.y)/43.+.5)-.5)*43.;
			float dist = min(stitch.x,stitch.y);
			finish *= .71+.31*smoothstep(.15,5.,dist)+.11*rule(dist-2.,.7,aa);
			finish *= .77+.23*smoothstep(.99,1.083,UV2.y);
		}
	} else {
		// Burnished high points, dark cut lines and a faint broken grain.
		float patina = 1.0-smoothstep(.0,13.,d);
		ink += vec3(.116,.059,.022)*patina*(.95+wear.r);
		finish += .12*patina + .15*mottling.b;
		rough -= .085*patina;
		finish *= .80+.20*smoothstep(.0,7.,d);
		// Broken diagonal scuffs along the grain of stretched leather.
		float nick = abs(fract(dot(p,vec2(.028,.011))+.24*wear.g)-.5);
		float scratches = (1.-smoothstep(.002,.035,nick))*smoothstep(.0,.18,mottling.r);
		finish += .21*close*scratches;
	}
	if (style >= 16) {
		float seam = rule(d-5.0,1.42,aa);
		float dash = smoothstep(-.5,.04,cos(.94*t))*close+.38*(1.-close);
		float thread = rule(d-5.0,.89,aa)*dash;
		finish *= 1.-.45*seam;
		ink = mix(ink,dye(9)*1.4,thread*.92);
		if (style >= 32) {
			float gilt = rule(d-2.1,1.04,aa);
			ink = mix(ink,dye(5),gilt*.83);
			metal += .21*gilt;
			finish *= 1.-.27*rule(d-9.0,.76,aa);
		}
	}
	finish *= .36+.64*smoothstep(-1.6,1.9,d);
	// A strip cut through a panel reveals its darker underside.
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) {
		n = -n;
	}
	if (!FRONT_FACING) {
		finish *= .49;
	}
	vec3 tx = normalize(cross(n,abs(n.y)<.94 ? vec3(0.,1.,0.) : vec3(1.,0.,0.)));
	vec3 ty = cross(tx,n);
	NORMAL = normalize(n+(grain.g*tx+grain.b*ty)*relief_amount);
	ALBEDO = albedo_from_swatch(clamp(ink*finish,vec3(.012),vec3(.97)));
	METALLIC = metal;
	SPECULAR = cloth ? .19 : (alloy ? .8 : .34);
	ROUGHNESS = clamp(rough+grain.r*.14+wear.b*.16,.23,.95);
}
