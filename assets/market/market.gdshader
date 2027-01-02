shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://player/skin/palette.gdshaderinc"
#include "res://assets/havens/wet_cloth.gdshaderinc"
#include "res://levels/world/wind.gdshaderinc"

// UVs are in metres. The finish is packed into alpha, so each piece draws
// in one opaque pass, including the metal fittings and embroidered hems.
uniform sampler2D fibres : repeat_enable, filter_linear_mipmap;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;

const int LINEN = 0;
const int WOOL = 1;
const int VELVET = 2;
const int BRAID = 3;
const int LEATHER = 4;
const int BRASS = 5;
const int METAL = 6;
const int WOOD = 7;
const int PAINT = 8;
const int ROPE = 9;
const int FRUIT = 10;
const int LEAF = 11;
const int EARTH = 12;
const int GLAZE = 13;
const int LAMP = 14;
const int DAMASK = 15;
const int STITCH = 16;
const int HONEY = 17;
const int SCALE = 18;
const int LOAF = 19;
const int CHEESE = 20;
const int WHEAT = 21;
const int SHEARS = 22;

void vertex() {
	// Wind weights grow towards the loose ends of the hanging goods. The
	// trim on the canopy shares the motion of the fabric underneath it.
	if (UV2.y > 0.) {
		vec2 anchor = MODEL_MATRIX[3].xz;
		float phase = dot(anchor, vec2(.346, .691));
		vec2 gust = wind_at(anchor, phase, TIME);
		float a = VERTEX.x*3.1 + VERTEX.y*1.6 + TIME*1.9 + phase;
		float ripple = sin(a);
		VERTEX.z += UV2.y * (.020*ripple + .049*gust.x);
		VERTEX.x += UV2.y * .041*gust.y;
		VERTEX.y += UV2.y * .012*(.5+.5*ripple);
		NORMAL.x -= .062*UV2.y*cos(a);
	} else if (UV2.y < 0.) {
		// Small angle approximation. Tilt the beam but keep both pans level.
		float arm = UV2.y + 1.;
		float tilt = .019*sin(TIME*2.7) + .011*sin(TIME*1.72);
		VERTEX.y += arm * tilt;
	}
}

float motif(vec2 p, float filter_width) {
	// Lozenges, alternating small four-petal flowers and seed stitches.
	vec2 q = p / vec2(.054, .069);
	q = vec2(q.x + q.y, q.y - q.x);
	vec2 local = fract(q)-.5;
	float edge = max(abs(local.x), abs(local.y));
	float petal = min(length((abs(local)-vec2(.13,0.))*vec2(.73,1.9)),
			length((abs(local)-vec2(0.,.13))*vec2(1.9,.73)));
	float thread = min(abs(edge-.424), abs(edge-.34));
	float border = 1. - smoothstep(.01,.033+filter_width,thread);
	float flower = 1. - smoothstep(.043,.079+filter_width,petal);
	return max(border*.59,flower)*(1.-smoothstep(.021,.12,filter_width));
}

// The stitching follows the canopy's own UVs so it stays on the folds in wind.
float trade_mark(vec2 p, bool grocer, bool ivory, float width) {
	vec2 a = abs(p);
	float cord = abs(dot(a, vec2(.8, .6)) - .087) - .004;
	float studs = length(vec2(a.x - .137, p.y)) - .010;
	float d = min(cord, studs);
	if (ivory) {
		// Four petals alternating with the service emblem.
		float petal = min(length((a-vec2(.032,0.))*vec2(.51,1.)),
				length((a-vec2(0.,.042))*vec2(1.,.43)));
		d = min(d, petal - .014);
	} else if (grocer) {
		float stem = max(a.x - .004, abs(p.y + .017) - .074);
		float crown = length(vec2(p.x, (p.y-.069)*.42)) - .012;
		vec2 grain = vec2(a.x-.024, mod(p.y+.017,.034)-.017);
		float kernel = length(vec2(dot(grain,vec2(.36,.34)),
				dot(grain,vec2(-.69,.72)))) - .011;
		d = min(d, min(min(stem,crown), max(kernel, a.y-.051)));
	} else {
		// Two crossed blades with open bows and one pivot.
		float handles = abs(length(vec2(a.x-.027, p.y+.049))-.019) - .0058;
		float blade = abs(a.x - .52*abs(p.y+.002)) - .009 + .094*p.y;
		float pivot = length(p) - .013;
		d = min(d, min(pivot,min(handles,max(blade,abs(p.y-.020)-.057))));
	}
	float aa = max(.0006,width*.37);
	return (1. - smoothstep(-aa,aa,d)) * (1.-smoothstep(.017,.041,width));
}

void fragment() {
	vec3 dye = COLOR.rgb;
	int finish = int(round(255.*COLOR.a));
	float ao = UV2.x;
	float width = max(.00001, length(fwidth(UV)));
	vec3 grain = texture(fibres, UV*3.4).rgb-.5;
	float wash = texture(patina,UV*.76).r-.5;
	float rough = .83;
	float metal = 0.;
	float spec = .31;
	float bump = .001*grain.r;
	float bright = 1. + wash*.14;
	float rim = 0.;
	vec3 glow = vec3(0.);
	if (finish <= BRAID || finish == DAMASK || finish == SCALE || finish == STITCH || finish == WHEAT || finish == SHEARS) {
		vec2 weave = sin(UV*vec2(3180.,2550.));
		float threads = (weave.x*.54+weave.y*.46)*(1.-smoothstep(.0004,.0018,width));
		bright += threads*.117 + grain.b*.37;
		bump += .00026*threads;
		rim = finish == VELVET ? .36 : .105;
		if (finish == WHEAT || finish == SHEARS) {
			bool ivory = dye.g > .74;
			bool grocer = finish == WHEAT;
			float mark = trade_mark(UV,grocer,ivory,width);
			vec3 dark = grocer ? vec3(.07,.34,.28) : vec3(.54,.14,.12);
			vec3 thread = ivory ? dark : vec3(1.,.79,.32);
			dye = mix(dye, thread, mark);
			bump += .0017*mark;
			rough -= .18*mark;
		} else if (finish == DAMASK) {
			float embroidery = motif(UV,width*25.);
			dye = mix(dye,vec3(.99,.74,.36),embroidery*.22);
			bump += .00052*embroidery;
		} else if (finish == BRAID) {
			float stitch = motif(UV*1.6,width*38.);
			dye = mix(dye,vec3(1.,.79,.41),stitch*.86);
			bump += .00072*stitch;
		} else if (finish == SCALE) {
			float row = fract(UV.y*100.);
			float stripe = fract(UV.y*20.) < .20 ? .018 : .009;
			float mark = (1.-smoothstep(.07,.17,abs(row-.5)))*step(UV.x,stripe);
			bright -= .75*mark*(1.-smoothstep(.001,.004,width));
		} else if (finish == STITCH) {
			bright += .24*cos(860.*UV.y)*(1.-smoothstep(.001,.006,width));
		}
	} else if (finish == BRASS || finish == METAL) {
		rough = .39 - .17*wash + .23*grain.b;
		metal = finish == BRASS ? .62 : .52;
		spec = .66;
		bright += .49*wash + .35*grain.g;
		bump *= .48;
	} else if (finish == LEATHER) {
		bright += .34*wash + .45*grain.b;
		rough = .61 - .3*grain.g;
	} else if (finish == WOOD || finish == PAINT) {
		// Long grain follows each cut plank. Layer open pores over broad annual rings.
		vec2 p = UV+vec2(.015*wash,0.);
		float streaks = texture(patina,p*vec2(4.7,.58)).r-.5;
		float pores = texture(patina,p*vec2(19.,2.8)).r-.5;
		float line = .5+.5*sin(p.x*169. + 2.8*streaks + .5*sin(UV.y*32.));
		float early = line*line*line*line * (1.-smoothstep(.006,.026,width));
		float grain_size = finish == WOOD ? 1. : .45;
		bright += grain_size*(.26*wash + .43*streaks + .28*pores - .095*early);
		bump += grain_size*(.0011*streaks + .0007*pores - .00094*early);
		rough = finish == WOOD ? .81 : .54;
	} else if (finish == ROPE) {
		float strand = sin(UV.y*342. + UV.x*128.);
		strand *= 1.-smoothstep(.003,.013,width);
		bump += strand*.0014;
		bright += .18*strand + .3*grain.g;
	} else if (finish == LAMP) {
		float phase = dot(MODEL_MATRIX[3].xz, vec2(.37,.54));
		float flame = .94 + .054*sin(TIME*4.64+phase) + .042*sin(TIME*9.6+phase*2.);
		// Mortised amber panes darken at the leaded edges.
		vec2 pane = vec2(fract(UV.x*10.)-.5, (UV.y+.025)*4.1);
		float light = exp(-3.2*pane.x*pane.x - 6.*pane.y*pane.y);
		dye = mix(dye*.86,vec3(1.,.945,.703),light);
		glow = albedo_from_swatch(dye) * flame*(.76+.34*light+.10*wash);
		bright = .24;
		rough = .39;
		bump *= .32;
	} else if (finish == FRUIT) {
		// Pores and wax bloom, with a tighter highlight than the dry leaves.
		float spot = smoothstep(.18,.27,grain.g);
		float rind = texture(patina,UV*9.5).r-.5;
		float speck = smoothstep(.23,.36,rind+.29*grain.b);
		dye = mix(dye,vec3(.98,.75,.38),.38*speck);
		bright += .14*rind+.16*grain.r+.15*wash-.21*spot;
		bump = .00021*grain.b + .00038*rind-.00027*spot;
		spec = .46;
		rough = .51 + .19*grain.g;
		rim = .19;
	} else if (finish == LEAF) {
		float stem = 1.-smoothstep(.0004,.0017,abs(UV.x));
		float veins = sin(469.*(UV.y-abs(UV.x)));
		bright += .36*stem + .108*veins*(1.-smoothstep(.002,.006,width));
		rough = .68;
	} else if (finish == EARTH || finish == LOAF) {
		float pits = texture(patina,UV*8.).r-.5;
		bright += .23*grain.g + .22*pits;
		if (finish == LOAF) {
			float u = UV.x-.006*cos(UV.y*23.);
			float x = mod(u+.034,.068)-.034;
			float cut = length(vec2(x/.015,UV.y/.117))+.29*pits;
			float opening = 1.-smoothstep(.59,.98,cut);
			opening *= (1.-smoothstep(.094,.102,abs(u)))*(1.-smoothstep(.002,.011,width));
			dye = mix(dye,vec3(.99,.78,.46),opening*.86);
			float flour = smoothstep(.17,.34,pits+.30*grain.g);
			dye = mix(dye,vec3(.97,.82,.59),flour*.31);
			bump += .0013*pits;
			bright *= .88;
			spec = .12;
			rough = .94;
		} else {
			bright += .14*sin(438.*UV.x + .9*sin(UV.y*26.))*(1.-smoothstep(.002,.007,width));
		}
	} else if (finish == CHEESE) {
		bright += .08*grain.g;
		bump *= .28;
		rough = .68;
	} else if (finish == HONEY) {
		glow = albedo_from_swatch(dye)*.18;
		rough = .24;
		rim = .26;
	} else if (finish == GLAZE) {
		spec = .83;
		rough = .24;
		bump *= .24;
		bright += .23*wash;
	}
	// Screen-space surface gradient avoids tangent splits along sewn edges.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 x = cross(dy, NORMAL);
	vec3 y = cross(NORMAL, dx);
	float area = dot(dx, x);
	vec3 slope = (x*dFdx(bump) + y*dFdy(bump)) * sign(area) / max(1.e-10,abs(area));
	NORMAL = normalize(NORMAL - clamp(slope, vec3(-.26), vec3(.26)));
	ALBEDO = albedo_from_swatch(clamp(dye * bright * mix(.43,1.,ao),vec3(.0),vec3(1.)));
	SPECULAR = spec*ao;
	ROUGHNESS = clamp(rough,.15,1.);
	METALLIC = metal;
	RIM = rim;
	RIM_TINT = .72;
	EMISSION = glow;
	wet_cloth(ALBEDO, ROUGHNESS, SPECULAR, METALLIC, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
}
