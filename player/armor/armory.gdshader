shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://player/skin/palette.gdshaderinc"
#include "res://player/armor/dyes.gdshaderinc"

uniform int lining = 0;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

vec3 swatch_for(int kind) {
	switch (kind) {
		case 0: return vec3(.38,.184,.094);
		case 1: return vec3(.265,.093,.069);
		case 2: return vec3(.179,.107,.079);
		case 3: return vec3(.55,.32,.153);
		case 4: return vec3(.069,.051,.056);
		case 5: return vec3(.91,.67,.316);
		case 6: return vec3(.606,.346,.156);
		case 7: return swatch(wool.rgb);
		case 8: return swatch(lining_dye.rgb);
		case 9: return vec3(.92,.807,.593);
		case 10: return vec3(.321,.343,.383);
		case 11: return mix(swatch(wool.rgb),vec3(.69,.46,.38),.29);
		case 12: return swatch(plate.rgb);
		case 13: return swatch(edging.rgb);
		case 14: return vec3(.54,.57,.60);
		default: return swatch(jewel.rgb);
	}
}

// Four-in-one mail. The second row hangs half a pitch across and leans
// the opposite way. Alternate which edge of the wire passes over the next.
vec3 ring(vec2 p, float lean, float aa) {
	vec2 cell = fract(p + .5) - .5;
	vec2 q = vec2(cell.x*1.01,cell.y+lean*cell.x*.39);
	float d = length(q);
	float wire = rule(d-.412, .098, aa);
	float crown = 1.-smoothstep(.0,.116,abs(d-.407));
	float brightness = .36+.55*crown + .44*rule(d-.39+.039*sign(q.y)*lean,.022,aa);
	return vec3(wire,brightness,step(.0,q.x*lean));
}

float mail(vec2 p, float aa) {
	vec2 pitch = vec2(10.1,11.3);
	vec3 a = ring(p/pitch,1.,aa/14.);
	vec3 b = ring(p/pitch+.5,-1.,aa/14.);
	float first = mix(.26, a.y, a.x);
	float second = mix(.26, b.y, b.x);
	float links = mix(mix(first,b.y,b.x),mix(second,a.y,a.x),a.z);
	return mix(links,.68,smoothstep(.71,2.4,aa));
}

// Silk braid crossing through paired holes in each lacquered lath.
float lace(vec2 p, float aa) {
	float x = (fract(p.x/22.+.5)-.5)*22.;
	float twist = abs(x)-abs((fract(p.y/31.)-.5)*8.7);
	float cord = rule(twist,1.61,aa);
	float staple = rule(abs(x)-6.,.94,aa);
	return max(cord,staple*.7);
}

void fragment() {
	vec2 p = UV;
	vec2 edges = UV2;
	int style = int(round(COLOR.a*255.));
	bool lining_mail = family == 2 || family == 5 || family == 6;
	if (lining > 0) {
		p = UV * 1875.;
		edges = vec2(85.);
		style = lining == 1 ? 7 : 2;
		if (lining == 1 && lining_mail) {
			style = 14;
		} else if (lining == 2) {
			style = family == 2 ? 14 : 8;
		} else if (lining >= 4) {
			p = 1000.*vec2(rest.x+.67*rest.z,rest.y+.28*rest.z);
			style = lining == 4 ? 2 : (lining == 5 ? 1 : (lining == 6 ? 10 : 4));
		}
	}
	int kind = style % 16;
	if (lining > 0 && kind == 14) {
		p *= 1.53;
	}
	bool metal = (kind >= 5 && kind <= 6) || kind == 10 || (kind >= 12 && kind <= 14);
	bool textile = (kind >= 7 && kind <= 9) || kind == 11;
	bool lacquer = family == 4 && (kind == 12 || kind == 10);
	bool stone = kind == 15;
	float d = min(edges.x,edges.y);
	float t = edges.x < edges.y ? p.y : p.x;
	float scale = max(length(dFdx(p)),length(dFdy(p)));
	float aa = clamp(.43*scale,.19,4.5);
	float detail = 1.-smoothstep(.97,5.75,scale);
	vec3 base = swatch_for(kind);
	vec3 grain = texture(relief,p/68.).rgb-.5;
	vec3 wear = texture(relief,p/229.).rgb-.5;
	vec3 hue = texture(relief,p/456.).rgb-.5;
	float finish = .97 + grain.r*.25 + wear.g*.32 + hue.b*.23;
	float rough = .53;
	float alloy = .0;
	float bump = .25;
	float polish = .0;
	if (kind == 14) {
		finish = mail(p,aa) * (1. + hue.b*.38 + grain.r*.29);
		rough = .53;
		alloy = .28;
		bump = .57;
	} else if (metal || stone) {
		bool dark = kind == 10 || (kind == 12 && family == 5);
		bool gold = kind < 10 || (kind == 13 && family != 2 && family != 5);
		float patina = smoothstep(.02,.39,wear.b-.5*grain.r);
		float strip = 1.-smoothstep(0.,6.,d);
		float nicks = abs(fract(dot(p,vec2(.078,.031))+.095*grain.r)-.5);
		float scratches = (1.-smoothstep(.0,.06,nicks)) * smoothstep(.0,.14,hue.g);
		finish += .32*wear.b-.14*patina + strip*.19 + .27*scratches*detail;
		if (dark) {
			finish += .33*wear.b+.16*hue.r;
		}
		if (lacquer && kind == 10) {
			base = vec3(.092,.074,.095);
		}
		bump = dark ? .15 : .082;
		rough = (dark ? .36 : .273) + patina*.099 - strip*.097;
		alloy = gold ? .50 : .57;
		polish = dark ? .42 : .63;
		if (stone || lacquer) {
			rough = stone ? .153 : .233;
			alloy = .16;
			polish = .38;
			finish *= .93;
			bump = .051;
		}
	} else if (textile) {
		rough = .85;
		finish += .089*detail*sin(6.7*(p.x+p.y))*sin(6.7*(p.x-p.y));
		if (lining == 1 && family != 7) {
			vec2 stitch = abs(fract(vec2(p.x+p.y,p.x-p.y)/39.+.5)-.5)*39.;
			float dist = min(stitch.x,stitch.y);
			finish *= .64+.36*smoothstep(.15,5.,dist)+.11*rule(dist-2.,.7,aa);
		}
		if (family == 7) {
			vec2 cell = vec2(p.x+p.y,p.x-p.y);
			vec2 diam = abs(fract(cell / 52. + .5)-.5);
			float brocade = min(diam.x,diam.y);
			finish += .10*rule(brocade,.025,aa/52.)+.19*rule(length(diam-.5),.09,aa/52.);
		}
		if (lining == 2) {
			float joint = 1.-smoothstep(.0,.13,abs(UV2.y-.53));
			finish -= .20*rule(1000.*(abs(UV2.x-.5)-.119),1.6,aa);
			finish += .11*joint*sin(UV2.y*276.+UV2.x*172.+5.*wear.g);
		}
	} else {
		float patina = 1.-smoothstep(.0,13.,d);
		base += vec3(.116,.059,.022)*patina*(.95+wear.r);
		finish += .15*hue.b;
		rough -= .105*patina;
	}
	if ((style & 16) != 0) {
		float dash = smoothstep(-.5,.04,cos(.94*t))*detail+.38*(1.-detail);
		base = mix(base,swatch_for(9),rule(d-5.,.97,aa)*dash);
		finish *= 1.-.41*rule(d-5.,1.48,aa);
	}
	if ((style & 32) != 0) {
		float rim = rule(d-3.,1.75,aa);
		base = mix(base,swatch_for(13),rim);
		alloy = mix(alloy,.51,rim);
		finish *= 1.-.37*rule(d-6.,1.22,aa);
	}
	if ((style & 64) != 0 && family == 3) {
		// Darken the recessed root and polish the rolled lip of each scale.
		finish *= .63 + .37*smoothstep(0.,6.,d) + .25*rule(d-2.,.67,aa);
		finish *= 1.-.22*smoothstep(11.,45.,p.y);
	} else if ((style & 64) != 0) {
		float holes = rule(abs(fract(p.x/11.+.5)-.5)*11.,2.83,aa)*rule(edges.y-9.,3.12,aa);
		float knot = lace(p,aa)*smoothstep(5.,11.,edges.y);
		vec3 cord = kind == 12 ? vec3(.115,.071,.122) : vec3(.671,.129,.072);
		float gold = step(.58,fract((p.x+12.)/66.));
		cord = mix(cord, swatch_for(5),gold*.95);
		base = mix(base,cord,knot*.98);
		finish *= .75+.25*smoothstep(0.,8.,edges.y);
		finish *= 1.-holes*.68;
		polish *= 1.-knot;
	}
	if ((style & 128) != 0) {
		float wire = max(scroll(vec2(t,d-11.),aa),max(rule(d-2.,1.5,aa),rule(d-20.,1.,aa)));
		base = mix(base,swatch_for(13),wire*.95);
		finish *= (1.-.23*rule(d-11.,8.,aa))+.31*wire;
		alloy = mix(alloy,.44,wire);
	}
	finish *= .29+.71*smoothstep(-1.6,1.6,d);
	if (!FRONT_FACING) {
		finish *= .48;
		polish *= .24;
	}
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) {
		n = -n;
	}
	vec3 tx = normalize(cross(n,abs(n.y)<.94 ? vec3(0.,1.,0.) : vec3(1.,0.,0.)));
	vec3 ty = cross(tx,n);
	n = normalize(n+(grain.g*tx+grain.b*ty)*bump);
	if (polish > .0) {
		// A soft sky and ground reflection keeps the metal legible in
		// rooms without a reflection probe, including the inventory.
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,n);
		float sky = smoothstep(-.13,.19,ray.y);
		float strip = pow(max(0.,dot(ray,normalize(vec3(.61,.39,-.55)))),8.);
		float rim = pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
		finish += polish*(.45*sky+.62*strip+.57*rim-.31);
		vec3 bounce = mix(vec3(.66,.38,.27),vec3(.79,.90,1.),sky);
		EMISSION = bounce*albedo_from_swatch(base)*polish*(.055+.45*strip+.35*rim);
	}
	NORMAL = n;
	ALBEDO = albedo_from_swatch(clamp(base*finish,vec3(.012),vec3(.99)));
	METALLIC = alloy;
	SPECULAR = kind == 14 ? .35 : (textile ? .19 : (metal || stone ? .68 : .34));
	ROUGHNESS = clamp(rough+grain.r*.12+wear.b*.16,.16,.96);
}
