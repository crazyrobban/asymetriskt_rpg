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
	if (family == 13 && kind == 10) { return vec3(.159,.162,.188); }
	if (family == 10) {
		if (kind == 0) { return vec3(.197,.183,.156); }
		if (kind == 1) { return vec3(.247,.144,.082); }
		if (kind == 2) { return vec3(.104,.111,.111); }
	}
	switch (kind) {
		case 0: return family == 9 ? vec3(.218,.157,.129) : vec3(.34,.181,.099);
		case 1: return family == 9 ? vec3(.282,.125,.095) : vec3(.25,.105,.076);
		case 2: return family == 9 ? vec3(.135,.118,.111) : vec3(.187,.119,.084);
		case 3: return vec3(.45,.297,.165);
		case 4: return vec3(.071,.058,.048);
		case 5: return vec3(.636,.49,.286);
		case 6: return vec3(.46,.312,.166);
		case 7: return swatch(wool.rgb);
		case 8: return swatch(lining_dye.rgb);
		case 9: return vec3(.68,.56,.39);
		case 10: return vec3(.246,.239,.222);
		case 11: return mix(swatch(wool.rgb),vec3(.54,.44,.32),.18);
		case 12: return swatch(plate.rgb);
		case 13: return swatch(edging.rgb);
		case 14: return vec3(.476,.473,.448);
		default: return swatch(thread_dye.rgb);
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
	vec2 pitch = vec2(11.0,12.7);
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

// The generated meshes have no tangents. Use the actual UV gradients so
// small dents turn with the skinned panel, even on a raised or mirrored arm.
vec3 relief_normal(vec3 n, vec3 point, vec2 uv, vec2 slope) {
	vec3 a = cross(dFdy(point), n);
	vec3 b = cross(n, dFdx(point));
	vec3 t = a * dFdx(uv.x) + b * dFdy(uv.x);
	vec3 v = a * dFdx(uv.y) + b * dFdy(uv.y);
	float span = max(max(dot(t,t), dot(v,v)), 1.e-14);
	return normalize(n - (t*slope.x + v*slope.y) * inversesqrt(span));
}

void fragment() {
	vec2 p = UV;
	vec2 edges = UV2;
	int style = int(round(COLOR.a*255.));
	bool lining_mail = family == 2 || family == 5 || family == 6 || (family >= 11 && family <= 13);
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
	bool textile = (kind >= 7 && kind <= 9) || kind == 11 || kind == 15;
	bool lacquer = family == 4 && (kind == 12 || kind == 10);
	// UV2 holds the edge distances, including negative values for cut sides.
	float d = min(edges.x,edges.y);
	float t = edges.x < edges.y ? p.y : p.x;
	float scale = max(length(dFdx(p)),length(dFdy(p)));
	float aa = clamp(.43*scale,.19,4.5);
	float detail = 1.-smoothstep(.97,5.75,scale);
	vec3 base = swatch_for(kind);
	if (custom_dye && (kind < 3 || kind == 9)) {
		// The hide still has a warm undertone. Welts and brass stay natural.
		vec3 tint = kind == 2 ? swatch(lining_dye.rgb) : swatch(wool.rgb);
		// Waxed straps take a stain. The cloth underneath takes the full dye.
		float depth = kind == 9 ? .48 : .76;
		if (family == 10 && kind < 3) {
			depth = kind == 2 ? .18 : .49;
		}
		base = mix(base, tint * (kind == 1 ? .79 : 1.), depth);
	}
	float contact = lining > 0 ? 1. : COLOR.r;
	float phase = lining > 0 ? .0 : COLOR.b;
	float low = lining > 0 ? .0 : 1.-smoothstep(.032,.237,COLOR.g);
	vec2 surface_uv = p + vec2(731.7,411.3)*phase;
	vec3 grain = texture(relief,surface_uv/72.).rgb - .5;
	vec3 dye = texture(relief,surface_uv/438.).rgb - .5;
	vec4 forge = texture(patina,surface_uv/340.) - .5;
	float edge = 1.-smoothstep(0.,11.,d+grain.r*4.);
	float stain = smoothstep(.042,.43,forge.b+.29*dye.r+.12*grain.b);
	float cut = max(.0,-forge.a);
	float scratch = max(.0,forge.a);
	if (wear_grade == 2) {
		stain *= .12;
		cut *= .13;
		scratch *= .21;
		edge *= .58;
	} else if (wear_grade == 1) {
		stain = clamp(.28 + stain + .46*dye.r,0.,1.);
		cut *= 2.45;
		scratch *= 1.53;
	}
	float finish = .97 + grain.r*.226 + dye.g*.24 + .12*forge.b;
	float rough = .65;
	float alloy = .0;
	float polish = .0;
	vec2 slope = .21*grain.gb;
	if (kind == 14) {
		finish = mail(p,aa) * (1. + dye.b*.41 + grain.r*.28 - stain*.13);
		base = mix(base,vec3(.31,.22,.151),.31*stain);
		rough = .49 + stain*.14;
		alloy = .33;
		slope += .19*forge.rg;
	} else if (metal) {
		// Darken recesses and expose bare, worn metal on the rolled edges.
		bool dark = kind == 10 || (kind == 12 && (family == 5 || family == 12 || family == 13));
		float oxide = clamp(stain*.71 + (1.-contact)*.33 - edge*.53,0.,1.);
		float rub = clamp(edge*(.67 + .8*dye.r) + .91*scratch,0.,1.);
		vec3 tarnish = kind < 10 ? vec3(.19,.234,.18) : vec3(.306,.194,.118);
		base = mix(base,tarnish,oxide * (dark ? .48 : .35));
		base = mix(base,kind < 10 ? vec3(.84,.71,.45) : vec3(.74,.72,.663),rub*.42);
		finish += .17*dye.r - .16*oxide - .93*cut + .69*scratch + .08*phase;
		slope = (family == 6 ? .154 : .218)*forge.rg + .055*grain.gb;
		rough = (dark ? .47 : .418) + .168*oxide - .109*rub + .128*cut;
		alloy = .51 - .17*oxide + .08*rub;
		polish = .38 - .21*oxide + .11*rub;
		if (lacquer) {
			base = mix(swatch_for(kind),vec3(.359,.271,.157),rub*.37+cut*.4);
			rough = .351 + .136*oxide;
			alloy = .11;
			polish = .208;
			slope *= .61;
		}
	} else if (textile) {
		rough = .89;
		float nap = sin(6.7*(p.x+p.y))*sin(6.7*(p.x-p.y));
		finish += .11*detail*nap + .20*dye.b - .15*stain;
		slope += forge.rg*.18;
		if ((lining == 1 && family != 7 && family != 9 && family != 10) || (kind == 8 && family == 8)) {
			vec2 stitch = abs(fract(vec2(p.x+p.y,p.x-p.y)/45.+.5)-.5)*45.;
			float dist = min(stitch.x,stitch.y);
			finish *= .66+.34*smoothstep(.15,6.,dist)+.079*rule(dist-2.,.7,aa);
			if (family == 8 && kind == 8) {
				float thread = mix(.36,smoothstep(.0,.56,sin(1.43*p.x)),detail);
				base = mix(base,swatch(thread_dye.rgb),thread*rule(dist,1.,aa)*.62);
				slope += .058*sin(.14*p);
			}
		}
		if (lining == 2) {
			float joint = 1.-smoothstep(.0,.13,abs(UV2.y-.53));
			finish -= .20*rule(1000.*(abs(UV2.x-.5)-.119),1.6,aa);
			finish += .11*joint*sin(UV2.y*276.+UV2.x*172.+5.*dye.g);
		}
	} else {
		// Wax darkens the seams. Scuffed grain exposes the paler hide.
		float dry = clamp(.4*edge + .46*stain + cut + .64*scratch,0.,1.);
		base = mix(base,vec3(.51,.32,.172),dry*.46);
		finish += .18*dye.b+.18*forge.b+.041*phase-.49*cut+.35*scratch;
		slope += forge.rg*.29;
		rough = .598-.135*edge+.107*stain;
	}
	if ((style & 16) != 0) {
		float dash = smoothstep(-.48,.016,cos(.972*t))*detail+.38*(1.-detail);
		float hole = rule(d-4.9,1.3,aa);
		base = mix(base,swatch_for(9),rule(d-4.9,.78,aa)*dash*.9);
		finish *= 1.-.39*hole;
	}
	if ((style & 32) != 0) {
		float rim = rule(d-2.6,1.26,aa);
		base = mix(base,metal ? swatch_for(13) : swatch_for(3),rim*.61);
		finish *= 1.-.31*rule(d-5.3,1.2,aa);
	}
	if ((style & 64) != 0 && family == 3) {
		// Paired fastening holes in each scale and the shadow from the row above.
		float eye = length(vec2(edges.x-7.,p.y-18.5));
		finish *= .68+.32*smoothstep(0.,4.,d)+.21*rule(d-1.2,.54,aa);
		finish *= 1.-.23*smoothstep(12.,30.,p.y);
		finish *= 1.-.64*rule(eye,1.56,aa)+.18*rule(eye-2.,.54,aa);
		finish += .21*(phase-.5);
	} else if ((style & 64) != 0) {
		float holes = rule(abs(fract(p.x/11.+.5)-.5)*11.,2.83,aa)*rule(edges.y-9.,3.12,aa);
		float knot = lace(p,aa)*smoothstep(5.,11.,edges.y);
		vec3 cord = kind == 12 ? vec3(.123,.101,.084) : vec3(.411,.209,.118);
		base = mix(base,cord,knot);
		finish *= .75+.25*smoothstep(0.,8.,edges.y);
		finish *= 1.-holes*.68;
		polish *= 1.-knot;
		rough = mix(rough,.82,knot);
	}
	// Tiny stones are set into real bezels. Only the pale ones emit.
	if (style == 143) {
		if (family == 11) {
			base = vec3(.68, .87, .96);
			float light = wear_grade == 1 ? .23 : (wear_grade == 2 ? .54 : .4);
			EMISSION = vec3(.49, .81, 1.) * light * contact;
		} else {
			base = family == 12 ? vec3(.77,.267,.074) : vec3(.73,.666,.548);
		}
		rough = .39;
		slope *= .36;
	} else if ((style & 128) != 0) {
		float braid = max(scroll(vec2(t,d-11.),aa),max(rule(d-2.,1.5,aa),rule(d-20.,1.,aa)));
		base = mix(base,swatch_for(13),braid*.54);
		finish *= (1.-.19*rule(d-11.,8.,aa))+.24*braid;
	}
	float soil = low * smoothstep(-.32,.42,forge.b + .71*dye.b + .17*grain.r);
	if (wear_grade == 2) {
		// Burnished high spots, fresh wax and an intact, even nap.
		soil *= .04;
		finish = mix(finish,1.10,kind == 14 ? .06 : .26);
		finish += .05;
		slope *= .69;
		rough -= metal ? .115 : .084;
		polish += metal ? .14 : .035;
	} else if (wear_grade == 1) {
		// Local to the cutting pattern so a scrape travels with the skin.
		// Oxide gathers at the rolled margins. Cloth fades to the warp.
		vec2 sw = surface_uv * mat2(vec2(.82,.57),vec2(-.57,.82));
		vec2 cell = fract(sw / vec2(108.,57.) + .5) - .5;
		float gouge = (1.-smoothstep(.19,.42,abs(cell.x))) * rule(cell.y*57. +
				2.3*forge.r + .9*grain.g,1.07,aa);
		float damage = smoothstep(.026,.26,forge.b*.71+dye.r+.42*grain.g+.47*edge);
		vec3 frayed = textile ? vec3(.56,.49,.39) : vec3(.49,.31,.187);
		base = mix(base,metal ? vec3(.32,.182,.098) : frayed,damage*(metal ? .68 : .43));
		base = mix(base,metal ? vec3(.74,.67,.55) : frayed,gouge*.69);
		finish *= .81 + .23*dye.b - .22*damage + .32*gouge;
		rough += .13;
		slope += .28*forge.rg + .38*gouge*vec2(.57,.82);
		polish *= .49;
		soil = min(1.,soil * 1.55 + .15*damage);
	}
	base = mix(base,vec3(.193,.144,.097),soil*.64);
	finish *= (.69+.31*contact) * (.44+.56*smoothstep(-1.6,1.8,d));
	if (!FRONT_FACING) {
		finish *= .45;
		polish *= .24;
	}
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW)<0.) {
		n = -n;
	}
	n = relief_normal(n,VERTEX,p,slope);
	if (polish > .0) {
		// Soft horizon in probe-free rooms. The metal still needs incident light.
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,n);
		float sky = smoothstep(-.28,.25,ray.y);
		float strip = pow(max(0.,dot(ray,normalize(vec3(.61,.39,-.55)))),7.);
		float rim = pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
		finish += contact*polish*(.46*sky+.49*strip+.57*rim-.28);
		base *= mix(vec3(1.02,.96,.91),vec3(.945,.99,1.05),sky);
	}
	NORMAL = n;
	ALBEDO = albedo_from_swatch(clamp(base*finish,vec3(.012),vec3(.98)));
	METALLIC = alloy * (1.-.65*soil);
	SPECULAR = textile ? .18 : (metal ? .49 : .32);
	ROUGHNESS = clamp(rough+grain.r*.113+dye.b*.114+soil*.21+.129*(1.-contact),.26,.961);
	float film = max(rain_film(mat3(INV_VIEW_MATRIX) * n, grain.r), leg_film(rest.y, grain.r));
	ALBEDO *= 1. - (metal ? .11 : .32) * film;
	ROUGHNESS = mix(ROUGHNESS, .16 + .14*grain.b, .73*film);
	SPECULAR += .26 * film;
}
