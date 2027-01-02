#include "res://player/skin/palette.gdshaderinc"
#ifdef STREET_WEAR
#include "res://assets/havens/wet_cloth.gdshaderinc"
#endif

// UV is measured in metres. UV2 contains baked occlusion and a signed
// cloth weight. Packed finish numbers match tools/market/mesh and tavern/craft.
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
// Shared tankards stay full. Each player gets a private fill value.
uniform float drained : hint_range(0., 1.) = 0.;
varying float stein_height;
uniform vec2 lift = vec2(0.);
uniform vec2 sway = vec2(0.);

void vertex() {
	stein_height = VERTEX.y;
	if (int(round(COLOR.a*255.)) == 26 && drained > 0.) {
		VERTEX.xz *= 1. - smoothstep(.60,1.,drained);
		VERTEX.y = mix(VERTEX.y,.029,drained);
	}
	float w = UV2.y;
	if (abs(w) > 0.0001) {
		float side = step(0., w);
		float y = abs(w)*mix(lift.x,lift.y,side);
		VERTEX.y += y;
		VERTEX.x += abs(w)*mix(sway.x,sway.y,side);
		VERTEX.z -= .34*y;
		NORMAL.y -= y*2.;
	}
}

float grain_id(vec2 p) {
	vec3 v = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float stars(vec2 p, float w) {
	vec2 cell = fract(p)-.5;
	vec2 d = abs(cell);
	float e = max(d.x,d.y);
	float diag = d.x+d.y;
	float border = min(abs(diag-.40),abs(diag-.47));
	float sprig = min(length((d-vec2(.13,0.))*vec2(.57,1.9)),
			length((d-vec2(0.,.13))*vec2(1.9,.57)));
	float dotwork = 1.-smoothstep(.023,.042+w,min(abs(e-.48),min(sprig-.026,border)));
	return dotwork*(1.-smoothstep(.08,.33,w));
}

void fragment() {
#ifdef STREET_WEAR
	if (outside_crowd(VERTEX, FRAGCOORD.xy)) {
		discard;
	}
#endif
	vec3 dye = COLOR.rgb;
	int finish = int(round(255.*COLOR.a));
	float width = max(.00001,length(fwidth(UV)));
	float ao = UV2.x;
	vec3 grain = texture(fibres,UV*3.1).rgb-.5;
	float wash = texture(patina,UV*.82).r-.5;
	float pits = texture(patina,UV*9.).r-.5;
	float spec = .32;
	float rough = .79;
	float metal = 0.;
	float bump = .0013*grain.r;
	float bright = 1. + wash*.15;
	float rim = 0.;
	vec3 glow = vec3(0.);
	vec3 reflected = reflect(-VIEW,NORMAL);
	float edge = pow(clamp(1.0-abs(dot(VIEW,NORMAL)),0.,1.),2.);
	if (finish < 4 || finish == 15 || finish == 16 || finish == 30 || finish == 33) {
		float period = finish == 30 ? .24 : .071;
		float brocade = stars(UV/period,width/period);
		float thread = dot(sin(UV*vec2(3140.,2520.)),vec2(.6,.4))*(1.-smoothstep(.00045,.0019,width));
		bright += thread*.118 + .37*grain.b;
		bump += .0003*thread;
		rim = finish == 2 ? .46 : .17;
		if (finish == 15 || finish == 3 || finish == 30) {
			dye = mix(dye,vec3(.94,.66,.29),brocade*(finish == 3 ? .91 : (finish == 30 ? .38 : .24)));
			bump += .0013*brocade;
		}
		if (finish == 33) {
			dye *= vec3(1.,.92,.86);
			rough = .44;
			rim = .56;
		}
	} else if (finish == 34) {
		// Match the warmth of the neck above the choker under candlelight.
		vec2 spot = UV*187.;
		float freckles = grain_id(floor(spot));
		float mask = (1.-smoothstep(.06,.23,length(fract(spot)-.5))) * smoothstep(.91,.99,freckles);
		dye *= 1.-vec3(.16,.29,.34)*mask*(1.-smoothstep(.0008,.0021,width));
		bright = 1.+.067*wash+.13*grain.r+.058*pits;
		rough = .63;
		spec = .17;
		bump *= .14;
		rim = .07;
	} else if (finish == 4) {
		bright += .42*wash + .63*grain.b;
		rough = .62 - .37*pits;
	} else if (finish == 5 || finish == 6) {
		float gold = float(finish == 5);
		metal = .44+.17*gold;
		rough = .38 - .29*wash + .22*grain.b;
		spec = .62;
		bright += .29*wash + .35*grain.g;
		bump *= .42;
		// Warm reflections of the windows and candles in hammered metal.
		float sheen = pow(max(0.,sin(reflected.x*14.+reflected.z*3.)),14.);
		glow = dye*(.08+.18*edge+.15*sheen)*ao*mix(.5,1.,gold);
	} else if (finish == 7 || finish == 8) {
		vec2 p = UV+vec2(.019*wash,0.);
		float streak = texture(patina,p*vec2(5.2,.51)).r-.5;
		float pore = texture(patina,p*vec2(26.,2.8)).r-.5;
		float growth = .5+.5*sin(p.x*182.+3.7*streak+.81*sin(p.y*18.));
		float dark = pow(growth,5.)*(1.-smoothstep(.005,.023,width));
		float strength = finish == 7 ? 1. : .45;
		bright += strength*(.27*wash+.64*streak+.45*pore-.15*dark);
		bump += strength*(.0011*streak+.0011*pore-.0013*dark);
		rough = (finish == 7 ? .65 : .47)-.24*wash;
	} else if (finish == 9) {
		float strand = sin(UV.y*322.+UV.x*145.)*(1.-smoothstep(.002,.011,width));
		bump += strand*.0014;
		bright += .18*strand+.33*grain.g;
	} else if (finish == 14 || finish == 25) {
		float phase = dot(MODEL_MATRIX[3].xz, vec2(.37,.54));
		float flame = .94+.054*sin(TIME*4.64+phase)+.042*sin(TIME*9.6+phase*2.);
		float pane = .85 + .34*wash+.19*pits;
		glow = dye*(finish == 14 ? flame*1.28 : .95)*pane;
		bright = .12;
		rough = .32;
		bump *= .3;
	} else if (finish == 26) {
		// Champagne-coloured foam, pinprick bubbles and broad, soft highlights.
		vec2 cells = UV*295.;
		vec2 q = fract(cells)-.5;
		float seed = grain_id(floor(cells));
		float d = length(q)-.055-seed*.28;
		float pore = (1.-smoothstep(-.07,.05,d))*(1.-smoothstep(.0003,.0017,width));
		dye = mix(dye,vec3(1.,.76,.39),.37*pore);
		glow = dye*(.54+.12*grain.b+.13*edge)*mix(.36,1.,ao);
		bump = .00045*grain.r-.0004*pore;
		bright = .83;
		rough = .59;
		spec = .46;
	} else if (finish == 27) {
		// Opaque amber with light transmitted through the ale. No alpha
		// sorting against other glasses, hair or the foam at the rim.
		float h = clamp(UV.y/.17,0.,1.);
		float turn = reflected.x*4.65+reflected.z*1.7;
		float reflection = pow(.5+.5*sin(turn*5.),27.)*(.54-.25*reflected.y);
		float gold = .26+.46*(1.-h)+.12*sin(202.*UV.x)+.24*edge;
		vec3 hue = mix(vec3(.69,.17,.025),vec3(1.,.75,.132),gold);
		float sparkle = 0.;
		for (int i=0;i<2;i++) {
			vec2 cells = vec2(UV.x*103.+float(i)*.45,(UV.y-TIME*(.043+.023*float(i)))*48.);
			float val = grain_id(floor(cells));
			vec2 local = (fract(cells)-.5)*vec2(.68,1.45);
			float ring = abs(length(local)-(.018+.047*val));
			sparkle += (1.-smoothstep(.009,.027,ring))*step(.68,val);
		}
		glow = hue*(.79+.1*wash)+vec3(1.,.84,.5)*sparkle*.44*(1.-smoothstep(.0008,.003,width));
		glow += vec3(1.,.94,.83)*(.68*reflection+.26*edge);
		float empty = smoothstep(.0,.006,stein_height - mix(.196,.014,drained));
		glow = mix(glow, vec3(.24,.22,.17)*(.21*edge+.7*reflection),empty);
		dye = mix(dye,vec3(.18,.16,.13),empty);
		bright = .44;
		rough = .195;
		spec = .73;
		bump *= .09;
	} else if (finish == 28 || finish == 29) {
		float flicker = .93+.12*sin(5.7*TIME+UV.y*65.)+.07*sin(8.63*TIME+UV.x*8.);
		glow = dye * flicker * (finish == 29 ? 1.14 : .34);
		rough = .53;
		bump *= .34;
	} else if (finish == 13 || finish == 17 || finish == 32) {
		rough = finish == 13 ? .24 : .32;
		spec = .71;
		glow = dye*(.09+.14*edge);
		if (finish == 17) {
			glow += dye*.38;
		}
		bump *= .32;
		rim = .23;
	} else if (finish == 23 || finish == 24 || finish == 31) {
		float relief = texture(patina,UV*2.7).r-.5;
		bump += .006*relief+.003*pits+.002*grain.b;
		rough = .93;
		bright += .35*wash+.25*relief+.22*grain.b;
		if (finish == 24) {
			bump *= .45;
		}
	} else {
		bright += .33*grain.g+.20*pits;
		bump *= .6;
	}
	// Screen-space surface gradient preserves grain across a carved edge.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 x = cross(dy, NORMAL);
	vec3 y = cross(NORMAL, dx);
	float area = dot(dx,x);
	vec3 slope = (x*dFdx(bump)+y*dFdy(bump))*sign(area)/max(1.e-10,abs(area));
	NORMAL = normalize(NORMAL-clamp(slope,vec3(-.26),vec3(.26)));
	ALBEDO = albedo_from_swatch(clamp(dye*bright*mix(.32,1.,ao),vec3(.0),vec3(1.)));
	SPECULAR = spec*ao;
	ROUGHNESS = clamp(rough,.15,1.);
	METALLIC = metal;
	RIM = rim;
	RIM_TINT = .72;
	EMISSION = albedo_from_swatch(max(vec3(0.),glow));
#ifdef STREET_WEAR
	wet_cloth(ALBEDO, ROUGHNESS, SPECULAR, METALLIC, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
#endif
}
