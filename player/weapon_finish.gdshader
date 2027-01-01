shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://player/skin/palette.gdshaderinc"
#include "res://player/surface_relief.gdshaderinc"

uniform int wear_grade = 0;
uniform sampler2D patina : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;

// tools/weapons/finish_import.gd stores the material group and weapon form
// in UV, and the original swatch in COLOR. Dimensions below are millimetres.
const int STEEL = 0;
const int EDGE = 1;
const int IRON = 2;
const int GOLD = 3;
const int LEATHER = 4;
const int WRAP = 5;
const int WOOD = 6;
const int STONE = 7;
const int ENAMEL = 8;

const int SWORD = 0;
const int GREATSWORD = 1;
const int DAGGER = 2;
const int AXE = 3;
const int GREATAXE = 4;
const int MACE = 5;
const int STAFF = 6;
const int HEATER = 7;
const int ROUND_SHIELD = 8;

varying vec3 rest;

void vertex() {
	rest = VERTEX * 1000.;
}

float stroke(float d, float width, float aa) {
	return 1. - smoothstep(width-aa, width+aa, abs(d));
}

// Fine wire following a twisting pair of leaves inside the fuller.
float braid(vec2 p, float aa) {
	float u = fract(p.y / 49. + .5) - .5;
	float leaf = cos(u*PI)*4.;
	float wire = stroke(abs(p.x)-leaf, .79, aa);
	float seed = stroke(length(vec2(p.x, u*9.)), 1.21, aa);
	return max(wire, seed);
}

// Inlaid lines, collars and stamps are anchored to the forged part.
float inlay(vec3 p, int form, int stock, float aa) {
	vec2 xy = vec2(abs(p.x), p.y);
	if (form <= DAGGER && stock != GOLD) {
		float scale = form == GREATSWORD ? 1.52 : (form == DAGGER ? .73 : 1.);
		vec2 blade = (xy - vec2(.0, form == DAGGER ? 172. : (form == GREATSWORD ? 262. : 242.))) / scale;
		float y = blade.y;
		float width = max(.0, 1.-y*.00061);
		float extent = form == GREATSWORD ? 620. : (form == DAGGER ? 224. : 415.);
		float fade = smoothstep(.0, 16., y)*(1.-smoothstep(extent-34.,extent,y));
		float trim = stroke(xy.x/scale-width*12., .65, aa/scale);
		float knot = braid(vec2(blade.x / max(.45,width), y),aa/scale);
		return fade * max(trim*.74,knot);
	}
	if ((form == AXE || form == GREATAXE) && stock == IRON) {
		vec2 head = (xy-vec2(.0,form == GREATAXE ? 930. : 545.));
		head /= form == GREATAXE ? vec2(1.235,1.48) : vec2(1.);
		float arc = length(head)-209.;
		float along = atan(head.y, max(head.x,.01))*209.;
		float band = max(stroke(abs(arc)-12.,1.35,aa),braid(vec2(arc,along)*.63,aa*.63));
		return band*smoothstep(133.,167.,head.x);
	}
	if (form == MACE && stock == IRON) {
		float d = abs(p.y-316.);
		float ring = max(stroke(d-124.,2.,aa), stroke(d-116.,1.,aa));
		float turn = atan(p.x,p.z)*6.;
		float tooth = stroke(d-97.-7.*cos(turn),1.6,aa);
		return max(ring, tooth);
	}
	if (form == STAFF && stock == WOOD) {
		float y = abs(p.y)-221.;
		float hoop = max(stroke(abs(y)-11.,2.,aa), stroke(y,4.,aa));
		float chevron = stroke(abs(p.y)-265.+abs(p.x)*.71,1.7,aa);
		float tip = abs(p.y-686.)-.32*abs(p.x);
		float crown = max(stroke(tip-27.,1.9,aa), stroke(tip-20.,1.,aa));
		return max(crown,max(hoop,chevron));
	}
	if (form == ROUND_SHIELD && stock == WOOD && p.z < -105.) {
		float band = length(xy)-238.;
		float wave = sin(atan(xy.y,max(xy.x,.01))*32.);
		return max(stroke(abs(band)-12.,1.4,aa),stroke(abs(band)-abs(wave)*7.,1.3,aa));
	}
	if (form == HEATER && stock == ENAMEL) {
		// Follow the taper of the painted heater. Stay inside the gilt rim.
		float rim = min(.96*(317.-xy.y-.297*xy.x), 262.-xy.x-.08*(xy.y-106.));
		rim = min(rim,262.-xy.x+.13*(xy.y-106.));
		rim = min(rim,.92*(239.-xy.x+.43*(xy.y+71.)));
		rim = min(rim,.75*(181.-xy.x+.88*(xy.y+207.)));
		rim = min(rim,.78*(380.+xy.y-.79*xy.x));
		return stroke(abs(rim-52.)-3.6,1.3,aa)*.73;
	}
	return .0;
}

// Coverage and a signed edge light for a tapered gouge.
vec2 scar(vec2 p, vec2 a, vec2 b, float width, float aa) {
	vec2 axis = b-a;
	float t = clamp(dot(p-a,axis)/dot(axis,axis),.0,1.);
	float half_width = width*(4.*t*(1.-t));
	vec2 d = p-a-axis*t;
	float weight = 1.-smoothstep(half_width-aa, half_width+aa, length(d));
	float edge = dot(d,normalize(vec2(-axis.y,axis.x)))/max(half_width,aa);
	return vec2(weight, weight*edge);
}

void fragment() {
	int stock = int(round(UV.x));
	int form = int(round(UV.y));
	bool damaged = wear_grade == 1;
	bool pristine = wear_grade == 2;
	bool metal = stock <= GOLD;
	vec3 p = rest;
	// Oblique projection avoids poles on cylindrical grips. The two scales
	// are shared with armor, so cuts and oxide stay the same size in a hand.
	vec2 uv = vec2(p.x+.67*p.z, p.y-.23*p.z);
	float aa = max(.19, .45 * max(fwidth(uv.x),fwidth(uv.y)));
	vec3 dye = texture(relief,uv/457.).rgb - .5;
	vec2 slant = mat2(vec2(.875,.484),vec2(-.484,.875)) * uv;
	vec4 forge = texture(patina,slant/294.) - .5;
	vec3 micro = texture(relief,uv/71.).rgb - .5;
	vec3 streak = texture(relief,uv/vec2(23.,314.)).rgb - .5;
	float close = 1.-smoothstep(.85,5.,aa);
	float age = pristine ? .04 : (damaged ? 1. : .38);
	float gash = max(.0,-forge.a);
	float lip = max(.0,forge.a);
	float scale = forge.b*.86+dye.r*.59+micro.b*.21;
	float tarnish = smoothstep(.028,.362,scale + age*.062);
	float dirt = clamp(tarnish*age + .12*age,.0,1.);
	vec3 base = COLOR.rgb;
	vec3 n = normalize(NORMAL);
	if (dot(n,VIEW) < .0) {
		n = -n;
	}
	float finish = .96 + micro.r*.154 + dye.g*.112;
	float rough = .62;
	float alloy = .0;
	float gloss = .0;
	vec2 slope = .13*micro.gb + .20*age*forge.rg;
	float line = inlay(p,form,stock,aa)*close;

	if (metal) {
		bool brass = stock == GOLD;
		bool honed = stock == EDGE;
		vec3 natural = brass ? vec3(.83,.56,.27) : vec3(.64,.73,.81);
		base = mix(base,natural,.25);
		if (stock == IRON) {
			base = mix(base,vec3(.23,.282,.31),.44);
		}
		float bevel = honed ? 1.-smoothstep(.0, 6., abs(p.z)) : .0;
		float heat = .48 + .34*sin(.019*p.y + .012*p.x) + .18*dye.b;
		float scale_line = smoothstep(-.02,.37,scale + heat*.22-.34*bevel);
		float rust = pristine ? .025*tarnish : (damaged ? .116+.85*scale_line : .38*tarnish);
		// Inlay sits below the surface. The outline catches shadow first.
		float trace = line*clamp(1.-1.84*age*gash - .61*age*tarnish,.0,1.);
		base = mix(base, vec3(.95,.694,.341), trace*.93);
		float dent = (1.-COLOR.a)*(damaged ? 1. : .0);
		float cleaned = clamp(dent*2. + bevel*1.3 + lip*(1.3+age*2.7),.0,1.);
		base = mix(base,vec3(.925,.933,.896),cleaned*(.18+.45*age));
		vec3 oxide = brass ? mix(vec3(.197,.155,.091),vec3(.161,.295,.26),heat) :
				mix(vec3(.24,.175,.132),vec3(.544,.282,.115),heat);
		base = mix(base,oxide,rust*(brass ? .77 : .83));
		base = mix(base,vec3(.88,.81,.706),min(1.,lip*age*1.5+.81*dent));
		if (pristine) {
			base = mix(base,brass ? vec3(1.,.809,.365) : vec3(.703,.84,1.),stock == IRON ? .04 : .12);
		}
		// A worn bevel still shows slivers of bright metal through the scale.
		finish += .14*streak.r + .16*dye.b + .21*forge.b;
		finish += (pristine ? .108 : (damaged ? .0 : -.099)) - .129*age - .14*rust;
		finish += (.51*lip-1.42*gash)*(.13+age*1.86);
		slope = (forge.rg+vec2(.21*streak.r,.0))*(.07+.39*age)+micro.gb*.043;
		rough = (honed ? .247 : .302) + .133*age + .28*rust - .095*cleaned;
		alloy = (.58-.135*age) * (1.-.65*rust);
		gloss = (.97-.32*age)*(1.-.65*rust);
	} else if (stock == STONE) {
		// Cloudy veins inside cut malachite, with a much deeper crystal on
		// the staff. Fissures dim it progressively without adding lights.
		float wave = sin(uv.y*.041 + sin(uv.x*.058) + .6*dye.r);
		float height = p.y-970.;
		float vein = (p.x+.18*p.z)-height*.31 + abs(sin(height*.046+.59))*14.
				+ abs(sin(.193*height))*3.-13.+dye.r*1.2;
		float fracture = stroke(vein,1.55,aa)+.71*stroke(vein-abs(height*.55),1.14,aa);
		if (form != STAFF) {
			float seam = p.x-sin(.142*p.y)*5.+sin(.292*p.z)*1.46;
			fracture = stroke(seam,.85,aa)+.58*stroke(seam+abs(p.z)*.26,.56,aa);
		}
		float core = 1.-smoothstep(8.,123.,abs(height)+.6*abs(uv.x));
		vec3 gem = mix(vec3(.013,.146,.204),vec3(.221,.91,.808),.56+.21*wave+.2*dye.b);
		float flecks = smoothstep(.34,.45,streak.g+.47*dye.r);
		base = mix(gem,base,.25)*(1.-.39*age);
		base += vec3(.24,.38,.51)*flecks*(1.-age)*close;
		base = mix(base,vec3(.012,.085,.118),clamp(fracture*(damaged ? 1. : .0),0.,1.));
		float rim = 1.-clamp(dot(n,VIEW),.0,1.);
		EMISSION = albedo_from_swatch(base)*(.08+.45*rim+.27*(1.-age)+.27*core+.28*(pristine ? 1. : .0));
		slope *= .36;
		gloss = .45;
		rough = .194+.29*age;
		alloy = .14;
	} else if (stock == ENAMEL) {
		float chips = smoothstep(.36,.43,scale+.25*gash+.2*age);
		base = mix(base,vec3(.016,.16,.205),.51);
		base = mix(base,vec3(.93,.73,.347),line*.84);
		base = mix(base,vec3(.38,.275,.16),chips*age);
		finish += .34*dye.g + .13*forge.b + .21 - .27*age;
		gloss = .45-.32*age;
		rough = .22+.24*age+.21*chips;
	} else if (stock == WOOD) {
		float fiber = sin(.91*uv.x+2.7*dye.r+streak.r*2.1)*close;
		base = mix(base,vec3(.57,.306,.138),.35);
		finish += .15*fiber+.57*streak.r+.31*dye.r;
		base = mix(base,vec3(.67,.466,.282),clamp(age*(gash*2.8+dirt*.34),.0,.8));
		if (form < HEATER) {
			// Follow the grain as the varnish wears off around the handle.
			float contact = abs(abs(p.y)-(form == STAFF ? 265. : 186.));
			float dry = smoothstep(.22,.38,.73*streak.r+.48*dye.r+.26*forge.b+.13*fiber
					+.18*(1.-smoothstep(.0,108.,contact)));
			base = mix(base,vec3(.86,.61,.387),dry*age*.92);
			float split = sin(.084*p.x+.54*streak.r+.19*abs(sin(.11*p.y)));
			float crack = stroke(split*13.-4.,1.4,aa)*(1.-smoothstep(33.,95.,contact));
			finish -= crack*age*.87;
		}
		finish -= age*(.17+dirt*.19);
		base = mix(base, vec3(.91,.611,.255), line * (1.-age*dirt));
		rough = .43+.27*age;
		gloss = .23;
		slope += vec2(.095*streak.r+.037*fiber,.0);
	} else {
		// Oiled hide and thread, abraded at the seams.
		base = mix(base,vec3(.264,.104,.062),.51);
		float wrap = fract(p.y/27. + atan(p.x,p.z)/TAU+.5)-.5;
		float seam = stroke(wrap*27.,1.48,aa);
		float ridge = stroke(wrap*27.-2.12,.93,aa);
		float worn = .05+gash*2.6+tarnish*.36;
		if (form < HEATER) {
			// Stitched edges on fresh leather give way to rubbed rawhide.
			float angle = atan(p.x,p.z);
			float thread = stroke(wrap*27.-4.7,.73,aa) * smoothstep(-.4,.15,cos(18.*angle));
			float tear = smoothstep(.17,.33,forge.b*.82+.48*micro.b+.33*streak.b+.17*seam);
			worn += tear*.82 + .25*ridge;
			base = mix(base, vec3(.901,.627,.363), thread*close*(.91-.81*age));
			base = mix(base, vec3(.31,.22,.17), age*.61);
			finish += pristine ? .113 : .0;
			slope += vec2(.07*tear, .09*thread-.12*seam);
		}
		base = mix(base,vec3(.79,.526,.282),age*clamp(worn,.0,.76));
		finish += (ridge*.276-seam*.384)*close;
		finish += .41*micro.r+.37*dye.g-.20*age;
		rough = .44+.32*age;
		gloss = .18;
		slope += .23*micro.gb;
	}
	if (form >= HEATER && !pristine && p.z < -96.) {
		vec2 face = p.xy + .98*micro.gb + 5.3*dye.rb;
		vec2 gouge = vec2(.0);
		if (form == ROUND_SHIELD) {
			gouge = scar(face,vec2(-297.,97.),vec2(-42.,-123.),6.,aa);
			gouge += scar(face,vec2(-208.,40.),vec2(-59.,-82.),1.8,aa);
			gouge += scar(face,vec2(269.,154.),vec2(64.,-161.),5.9,aa);
			gouge += scar(face,vec2(-85.,248.),vec2(42.,26.),3.8,aa);
		} else {
			gouge = scar(face,vec2(-264.,141.),vec2(-45.,-36.),5.4,aa);
			gouge += scar(face,vec2(-214.,117.),vec2(-84.,22.),2.,aa);
			gouge += scar(face,vec2(270.,56.),vec2(28.,-243.),6.6,aa);
			gouge += scar(face,vec2(159.,204.),vec2(-58.,145.),3.6,aa);
		}
		vec3 exposed = stock == WOOD ? vec3(.73,.489,.257) : vec3(.56,.59,.65);
		vec3 trough = exposed*(.67+gouge.y*.81);
		base = mix(base,trough,clamp(gouge.x,.0,1.)*(damaged ? .95 : .24));
		finish += age*(gouge.y*.42-gouge.x*.14);
		slope += vec2(-.83,.38)*gouge.y*age;
	}
	n = relief_normal(n,VERTEX,uv,slope);
	// A soft horizon keeps polished metal readable away from reflection probes.
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,n);
	float sky = smoothstep(-.04,.32,ray.y+.16*ray.x);
	float rim = pow(1.-clamp(dot(n,VIEW),.0,1.),3.);
	float strip = pow(max(.0,dot(ray,normalize(vec3(.48,.63,-.43)))),8.);
	// Broad, uneven reflections break up long flat blade faces.
	float gleam = ray.y+.133*ray.x + .157*sin(.010*p.y + .006*p.x + .31*streak.b);
	float bounce = exp(-12.*abs(gleam+.22));
	finish += gloss*(.32*sky+.37*strip+.57*rim+.38*bounce-.192);
	base *= mix(vec3(1.06,.95,.854),vec3(.915,1.,1.098),sky);
	NORMAL = n;
	ALBEDO = albedo_from_swatch(clamp(base*finish,vec3(.012),vec3(.98)));
	METALLIC = alloy;
	SPECULAR = metal ? .48 : .31;
	ROUGHNESS = clamp(rough+.12*micro.r+.13*dye.b,.16,.94);
}
