shader_type spatial;

#include "res://player/skin/palette.gdshaderinc"
#include "res://player/waterline.gdshaderinc"

// UV follows the original seams. UV2 and COLOR carry bind-space landmarks
// through the appearance morphs, skinning, turns and the inventory camera.
uniform sampler2D face_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D lines : filter_linear_mipmap, repeat_disable;
uniform sampler2D micro : filter_linear_mipmap, repeat_enable;
uniform sampler2D anatomy : filter_linear_mipmap, repeat_disable;
uniform sampler2D body_detail : filter_linear_mipmap, repeat_disable;
uniform float definition;
// Body and head are independently sheltered, per character.
uniform vec2 rain_film = vec2(0.);
uniform vec4 skin : source_color;
uniform vec4 cloth : source_color;
uniform bool female;
uniform int scar;
uniform vec4 hair : source_color;
uniform bool has_hair;
uniform int beard;
varying float skin_area;
varying float sheen;
varying float soft_skin;
uniform float flush : hint_range(0.0, 1.0);
uniform float freckles : hint_range(0.0, 1.0);
uniform float lip_tint : hint_range(0.0, 1.0);

#include "res://player/skin/outfit.gdshaderinc"

float patch(vec2 p, vec2 center, vec2 radius) {
	vec2 t = (p-center)/radius;
	return exp(-dot(t,t));
}

vec3 cell_noise(vec2 cell) {
	vec3 r = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	r += dot(r, r.yzx + 33.33);
	return fract((r.xxy + r.yzz) * r.zyx);
}

// A broken line inside each cell. Fade before the individual hairs are
// smaller than a pixel so the jaw does not shimmer at gameplay distances.
float stubble_fibers(vec2 uv) {
	vec3 seed = cell_noise(floor(uv));
	vec2 local = fract(uv)-(.292+.416*seed.xy);
	float slope = .98-1.42*seed.z;
	vec2 axis = normalize(vec2(slope,1.));
	float along = dot(local,axis);
	float across = dot(local,vec2(axis.y,-axis.x))+.079*along*along;
	float width = max(.027, .49*length(fwidth(uv)));
	float fade = 1.-smoothstep(.21,.56,width);
	float mask = (1.-smoothstep(.14,.332,abs(along)))*fade;
	return mask*(1.-smoothstep(.0,width+.026,abs(across)))*(.039/width);
}

float spots(vec2 p) {
	vec3 r = cell_noise(floor(p));
	float d = length(fract(p) - (0.25 + 0.5 * r.xy));
	float aa = max(fwidth(d), 0.018);
	float visibility = 1.0-smoothstep(.22,.85,length(fwidth(p)));
	float size = 0.044 + 0.176 * r.z * r.z;
	return visibility*(1.0 - smoothstep(size-aa, size+aa, d)) * smoothstep(0.15, 0.64, r.z);
}

float healed_cut(vec2 p, inout vec3 pigment) {
	bool nose = scar == 3;
	if (scar == 1) {
		p.x = -p.x;
	}
	vec2 start = nose ? vec2(-17.0, -31.0) : vec2(60.0, -6.0);
	vec2 cut = nose ? vec2(33.0, -8.0) : vec2(-19.0, -39.0);
	float t = clamp(dot(p-start, cut) / dot(cut,cut), 0.0, 1.0);
	float width = 4.0 * t * (1.0-t);
	float line = dot(p-start, normalize(vec2(-cut.y, cut.x))) + 0.37*sin(9.0*t)+0.27*sin(23.*t);
	float groove = (1.0-smoothstep(0.0, 1.6, abs(line)))*width;
	float edge = (1.0-smoothstep(0.0, 1.4, abs(line-1.5*width)))*width;
	pigment *= mix(vec3(1.0), vec3(0.89, 0.56, 0.47), groove);
	pigment = mix(pigment, vec3(1.0, 0.82, 0.75), edge*0.25);
	return 0.187*edge-0.414*groove;
}

// The mouth is measured on the undeformed face in millimetres. Use the same
// borders through width, fullness and expression changes, even in profile.
float lip_surface(vec2 p, float front, vec3 grain, vec3 mottling,
		inout vec3 pigment, inout float cavity, inout float relief, inout float gloss) {
	float x = abs(p.x);
	float y = -p.y;
	float fine = 1.-smoothstep(.26,1.05,fwidth(p.x));
	if (front <= 0. || x > 52. || y < 44. || y > 108.) {
		return 0.;
	}
	vec2 point = vec2(x,y);
	float column = exp(-.092*(x-5.35)*(x-5.35));
	float bow = 66.31 + .0087*x*x - 1.38*column;
	float roll = 86.27 - x*x*(.0091+.000017*x*x);
	float edge = min(y-bow,roll-y) + .49*mottling.g;
	float span = front*(1.-smoothstep(20.2,25.9,x));
	float body = span*smoothstep(-1.36,1.63,edge);
	float lower = smoothstep(74.1,77.4,y);
	float margin = span*exp(-1.27*(y-bow+.61)*(y-bow+.61));
	float seal = span*exp(-.125*(y-75.35)*(y-75.35));
	float corners = front*patch(point,vec2(22.9,75.4),vec2(3.43,3.25));
	float groove = front*patch(point,vec2(2.67,62.1),vec2(6.6,5.23));
	float fold = front*patch(point,vec2(0.,87.9),vec2(12.,4.7));
	// A deeper shade on the top plane and a soft, warm edge under the lower lip.
	vec3 tint = mix(vec3(1.019,.977,1.029),vec3(.861,.833,.867),lower);
	tint *= mix(vec3(1.),vec3(.94,.51,.61),lip_tint*mix(.56,1.,lower));
	pigment *= mix(vec3(1.),tint,body);
	// Give the raised bow a narrow rim and shade the corners of the mouth.
	float wing = front*patch(point,vec2(15.7,70.9),vec2(4.97,3.77));
	pigment *= 1.-wing*vec3(.114,.173,.187);
	pigment *= 1.-groove*vec3(.163,.241,.254)-fold*vec3(.091,.164,.236);
	pigment *= 1.+margin*(1.-smoothstep(2.7,11.,x))*vec3(.119,.108,.096);
	float centre = span*patch(point,vec2(0.,69.9),vec2(3.85,2.22));
	pigment *= 1.-centre*vec3(.205,.294,.311);
	pigment *= 1.-seal*mix(vec3(.332,.562,.574),vec3(.172,.269,.288),smoothstep(5.,17.,x));
	pigment *= 1.-corners*vec3(.397,.565,.61);
	cavity += .78*groove+.98*seal+.91*corners+.37*margin;
	// Break up the reflection on the lower lip. Fade the creases before a
	// pixel covers more than one, so highlights stay still at play distance.
	float bands = p.x*(.49-.007*(y-81.)) + .135*sin(.98*p.x) + .237*mottling.g;
	float crease = .5+.5*cos(TAU*bands+.65*grain.r);
	float ridges = (crease*crease-.34)*fine;
	float light = body*patch(point,vec2(3.98,79.86),vec2(5.48,1.23));
	float cleft = body*patch(point,vec2(0.,80.1),vec2(.65,3.6));
	pigment *= 1.+.014*ridges*body+light*(1.+1.06*ridges)*vec3(.129,.259,.303)-.127*cleft;
	relief += .035*margin + body*(.006+.029*lower)*ridges - .041*cleft;
	gloss += light*(1.12+.83*ridges);
	return body;
}

void fragment() {
	vec2 p = (UV2-vec2(.5, 1.685))*1000.0;
	vec2 side = vec2(abs(p.x), p.y);
	float front = smoothstep(0.57, 0.76, COLOR.g);
	float ao = clamp(COLOR.r,0.0,1.0);
	float h = UV2.y;
	vec3 base_skin = swatch(skin.rgb);
	vec3 pigment = base_skin;
	vec3 grain = texture(micro,UV*14.75).rgb-.5;
	vec3 mottling = texture(micro,UV*5.52).rgb-.5;
	float relief = grain.r*.277 + .179*mottling.r;
	float face = smoothstep(1.55,1.63,h);
	soft_skin = female ? smoothstep(1.515,1.599,h) : 0.;
	// Ease fine grain into the smoother planes of the face.
	float variation = (.065*grain.g+.124*grain.r+.06*mottling.g)*(1.0+.36*face);
	if (female) {
		relief *= 1.0-.34*soft_skin;
		variation *= .71-.087*soft_skin;
	}
	pigment *= vec3(.965,.99,1.055);
	pigment *= 1.0+variation;
	pigment *= vec3(1.0,1.0+.033*mottling.g,1.0+.051*mottling.g);
	float pale = smoothstep(.63,.84,base_skin.g);
	pigment *= mix(vec3(1.),vec3(1.034,.962,.929),pale);
	float gloss = 0.0;
	float cavity = 0.0;
	float smooth_lip = 0.0;
	vec4 outfit = vec4(0.);
	if (h > 1.55) {
		// Blue packs the distance to the scalp above .5 and beard below it.
		// Alpha stores the occlusion change on the finished female sculpt.
		float hair_zone = 2.*COLOR.b-1.;
		if (female) {
			float baked = (2.*COLOR.a-1.)*smoothstep(1.561,1.58,h);
			ao = clamp(ao+.697*baked,0.,1.);
		}
		vec2 atlas = (UV*2048.0 - vec2(1280.0,416.0))/vec2(768.0,1280.0);
		vec2 edge = min(atlas, vec2(1.0)-atlas);
		float mask = smoothstep(0.0,0.025,min(edge.x,edge.y))*smoothstep(1.558,1.603,h);
		vec3 sample_color = swatch(texture(face_map,atlas).rgb);
		vec3 average = female ? vec3(.91,.762,.672) : vec3(.857,.682,.563);
		vec3 ratio = clamp(sample_color / average, vec3(.24), vec3(1.4));
		pigment *= mix(vec3(1.0), ratio, mask*mix(.49, .96, front));
		float cheek = patch(side, vec2(43.0,-29.0),vec2(27.0,24.0));
		float bridge = patch(side, vec2(0,-32.0),vec2(15.0,23.0));
		float socket = patch(side, vec2(31.0,0.0),vec2(25.0,15.0));
		float lip = patch(side, vec2(0,-81),vec2(23.0,8.0));
		float warm = flush*(cheek+.53*bridge);
		if (female) {
			float pad = patch(side,vec2(48.,-32.),vec2(22.,16.));
			// Keep the pores, patchy colour and softer warm areas independent.
			float blood = .91*mottling.g+.19*grain.g;
			float pores = clamp(-1.57*mottling.r-.95*grain.r,.0,1.);
			float zone = (.59*cheek+.71*bridge)*front;
			pigment *= 1.+blood*vec3(.035,-.054,-.066)*front;
			pigment *= 1.-zone*pores*vec3(.215,.247,.302);
			pigment *= mix(vec3(1.),vec3(.977,.977,1.006),soft_skin);
			warm = flush*(.69*cheek+.89*pad+.288*bridge)*(1.+blood);
			relief -= .086*zone*pores;
			gloss -= .71*zone*pores;
			float planes = patch(side,vec2(52.,-16.),vec2(18.,11.));
			pigment *= 1.+front*planes*vec3(-.051,-.041,-.027);
			// Give the lower lid a gradual transition into the cheek.
			float eye_bag = patch(side,vec2(31.,-13.),vec2(23.,10.));
			float lower = patch(side,vec2(31.,-9.),vec2(15.,3.7));
			pigment *= 1.+front*(eye_bag*vec3(.018,.04,.055)+lower*vec3(.036,.024,.041));
		}
		float brow = patch(side,vec2(31.,4.),vec2(27.,7.));
		pigment *= 1.0 - front*(.088*socket+.138*brow)*(female ? .58 : 1.);
		pigment *= mix(vec3(1.0),vec3(1.04, .82, .741),warm*front);
		if (!female) {
			pigment *= mix(vec3(1.0),vec3(.89,.46,.54),lip*lip_tint*front);
		}
		// Use surface UVs so the size of each freckle follows the bridge of the nose.
		vec2 local = UV*2048.0+vec2(grain.r,mottling.r)*2.1;
		float specks = spots(local/8.87)+.68*spots(local/5.99)+.64*spots(local/3.8);
		vec2 local_uv = vec2(p.x/180.0,-p.y/256.0)+.5;
		vec3 folds = texture(lines,local_uv).rgb;
		float character = front*(female ? .31 : .86);
		pigment *= 1.0+(folds.g-.5)*character*.74;
		pigment *= mix(vec3(1.),vec3(1.05,.93,.90),folds.b*front);
		relief += (folds.r-.5)*.563*character*mask;
		float ear = patch(side,vec2(84.,-29.),vec2(16.0,33.0));
		vec2 local_ear = vec2(.83*(side.x-80.)-.56*((COLOR.g-.5)*333.33-6.),p.y+22.);
		// Ear cartilage. The recessed canal sits below the tragus and
		// the rim casts a soft shadow into the upper part of the bowl.
		float hollow = patch(local_ear,vec2(-2.2,-4.),vec2(4.5,4.8))*smoothstep(65.,72.,side.x);
		float ridge = patch(local_ear,vec2(7.5,1.),vec2(2.4,14.))*ear;
		ridge += .51*patch(local_ear,vec2(-7.3,-1.),vec2(3.1,5.7))*ear;
		ridge += patch(local_ear,vec2(3.4,-10.65),vec2(5.2,2.4))*ear;
		float arc = local_ear.y-.49*local_ear.x;
		ridge += .87*patch(vec2(local_ear.x,arc),vec2(2.,6.1),vec2(6.7,1.96))*ear;
		float upper = patch(local_ear,vec2(6.,13.4),vec2(7.1,6.9))*ear;
		float trench = patch(local_ear,vec2(11.,4.7),vec2(2.5,12.6))*ear;
		pigment *= 1.-hollow*vec3(.492,.59,.65)+.42*ridge-.38*upper-.29*trench;
		relief += .51*ridge-.21*hollow-.24*trench;
		pigment *= mix(vec3(1.),vec3(1.056,.86,.784),ear);
		pigment *= 1.-.37*ear*(1.0-ao);
		cavity = ear*.73+hollow-.23*ridge+front*(.45*socket
				+.8*patch(side,vec2(16.,-76.),vec2(18.,5.))
				+.7*patch(side,vec2(10.,-55.),vec2(8.,4.)));
		// Darken the recessed surfaces of the mouth and nostrils, including the
		// part of the mouth cavity outside the face texture.
		pigment *= 1.-.42*(1.-mask)*front*patch(side,vec2(0,-77),vec2(24,9));
		float depth = (COLOR.g-.5)*333.33;
		float nostril = patch(side,vec2(8.75,-47.9),vec2(5.15,3.57));
		nostril *= smoothstep(111.,118.,depth)*(1.-smoothstep(126.,134.,depth));
		nostril = smoothstep(.052,.51,nostril);
		if (female) {
			// Give the opening a curved roof. Let the alar wing and sill
			// catch light, even when viewed from the side.
			float arch_depth = side.y+.043*(side.x-8.3)*(side.x-8.3);
			float opening = patch(vec2(side.x,arch_depth),vec2(8.7,-48.7),vec2(3.79,2.64));
			nostril = max(1.74*opening*front,.18*nostril);
			nostril *= smoothstep(2.8,6.8,side.x)*(1.-smoothstep(9.1,13.,side.x));
			float sill = patch(side,vec2(13.9,-46.5),vec2(3.4,2.15))*front;
			pigment *= 1.+sill*vec3(.254,.282,.294);
			// A soft transition across the sides of the nose.
			float wing = patch(side,vec2(13.4,-40.2),vec2(6.4,8.9))*front;
			float arch = side.x+.052*(side.y+42.)*(side.y+42.);
			float rim = patch(vec2(arch,side.y),vec2(17.,-43.),vec2(1.94,8.5))*front;
			float base = patch(side,vec2(14.1,-48.),vec2(6.4,3.8))*front;
			float tip = patch(side,vec2(2.,-42.),vec2(9.,9.1))*front;
			float sidewall = patch(side,vec2(11.9,-31.),vec2(6.3,12.7))*front;
			float bridge_top = patch(side,vec2(0.,-23.),vec2(11.,16.8))*front;
			float column = patch(side,vec2(0.,-51.2),vec2(6.,4.9))*front;
			gloss += .81*tip*sqrt(tip)-.42*bridge-.29*sidewall;
			pigment *= 1.-bridge_top*vec3(.078,.08,.096);
			cavity += .68*wing+.56*rim+.61*base+.23*bridge+.68*sidewall;
			pigment *= 1.-column*vec3(.121,.215,.199)-sidewall*vec3(.091,.109,.13);
			pigment *= 1.-base*vec3(.027,.088,.083)-rim*vec3(.197,.226,.237);
			pigment *= 1.+tip*vec3(.065,.022,.051)+wing*vec3(.054,.083,.086);
		}
		pigment *= 1.-(female ? .449 : .792)*nostril;
		cavity += (female ? 1.01 : 1.38)*nostril+.61*patch(side,vec2(7.9,-50.),vec2(7.,4.3))*front;
		// Blend the roots into the skin using the same projected hairline
		// as the strips. Uncovered temples keep a few dark follicles.
		if (has_hair) {
			float scalp;
			if (female) {
				// Follow the rounded temple roots. Leave a few fine baby hairs along the edge.
				float temple = patch(side,vec2(54.,48.),vec2(16.,32.));
				float hairline = max(.0,hair_zone)+.284*temple*front;
				hairline += .13*patch(side,vec2(19.,63.),vec2(22.,20.))*front;
				scalp = smoothstep(.304,.624,hairline+.061*grain.b+.071*mottling.g);
				float strand = stubble_fibers(vec2(p.x-.33*p.y*sign(p.x),p.y)*vec2(.82,.32));
				scalp = max(scalp,.77*strand*smoothstep(.186,.43,hairline));
			} else {
				scalp = smoothstep(.255,.66,max(.0,hair_zone)+.18*grain.b+.122*mottling.g);
				float border = smoothstep(.23,.52,max(.0,hair_zone)+.19*grain.g);
				scalp = max(scalp,border*smoothstep(-.03,.22,grain.b)*.61);
			}
			pigment = mix(pigment,swatch(hair.rgb)*(.49+.58*grain.g),scalp*.88);
			cavity += scalp*.91;
		}
		if (!female) {
			float whiskers = (1.0-smoothstep(-81.0,-30.0,p.y+.49*(42.0-side.x)))*smoothstep(1.55,1.57,h);
			float follicle = smoothstep(.19,.51,grain.b);
			float beard_line = smoothstep(.48,.71,COLOR.g)*(1.-smoothstep(-81.,-21.,p.y-.23*(side.x-41.)));
			float sideburn = patch(side,vec2(65.,-39.),vec2(9.,37.))*smoothstep(.54,.65,COLOR.g);
			float stubble = smoothstep(1.55,1.569,h)*max(whiskers*front,max(beard_line,sideburn))*(1.0-lip);
			// The side projection wraps from the cheek to below the ear.
			vec2 local_skin = vec2(.73*p.x-sign(p.x)*227.*(COLOR.g-.5),p.y);
			float bristle = stubble_fibers(.62*local_skin+.06*grain.rg);
			float shadow = .108+.219*grain.b+.27*follicle+.47*bristle;
			pigment *= 1.0-stubble*shadow*vec3(1.,.87,.77);
			relief += .219*bristle*stubble;
			cavity += .34*stubble;
			relief += .054*stubble*grain.b;
			// Grazing growth around the temples and occipital bone on a shaved scalp.
			float hairline = smoothstep(1.663,1.728,h)*(1.-smoothstep(.462,.768,COLOR.g));
			float temples = patch(side,vec2(63.,39.),vec2(14.,21.))*front;
			hairline = max(hairline,.58*temples);
			float shaved = stubble_fibers(.97*local_skin+.086*mottling.gb);
			pigment *= 1.-hairline*(.44*grain.b+.35*follicle+.41+.36*shaved)*vec3(.42,.34,.298);
			relief += hairline*.128*grain.b+.14*hairline*shaved;
			// A soft transition into the short roots, with no solid outline.
			if (beard > 0) {
				float moustache = patch(side,vec2(12.,-59.7-.58*side.x),vec2(24.,10.));
				float fringe = 0.0;
				if (beard == 2) {
					float base = -83.3-.0068*side.x*side.x;
					fringe = (1.0-smoothstep(base-10.,base+2.,p.y+grain.g*12.0))*
							(1.0-smoothstep(24.,37.,side.x+grain.b*11.0))*front;
				} else if (beard > 2) {
					fringe = smoothstep(.23,.66,max(.0,-hair_zone)+.142*grain.g+.11*grain.b);
				}
				float roots = clamp(moustache*front+fringe,0.0,1.0);
				cavity += roots;
				pigment = mix(pigment,swatch(hair.rgb)*(.37+.57*grain.b),roots*.80*smoothstep(1.552,1.58,h));
				float curl = patch(side,vec2(11.,-70.8-.23*side.x),vec2(23.,7.));
				float shade = .41*curl+.26*patch(side,vec2(28.,-78.),vec2(14.,9.));
				pigment *= 1.-front*shade;
				cavity += front*shade;
			}
		}
		float marks = specks * min(1.0, 1.47*(cheek + .59*bridge));
		pigment *= 1.0 - freckles*front*marks*vec3(.23,.353,.406);
		if (female) {
			smooth_lip = lip_surface(p,front,grain,mottling,pigment,cavity,relief,gloss);
		} else {
			smooth_lip = lip*front;
			pigment *= 1.+front*patch(side,vec2(0.,-81.7),vec2(14.,4.8))*vec3(.079,.026,.067);
			float wet_line = patch(side,vec2(0.,-74.),vec2(23.,2.9));
			pigment *= 1.-.39*wet_line*front;
		}
		float lip_lines = sin(6.3*p.x+.49*p.y+7.0*grain.g);
		relief += (female ? .009 : .032)*lip_lines*lip*front;
		gloss += -.94*ear+front*(.54*bridge+.09*cheek+.33*lip+.26*patch(side,vec2(0.,42.),vec2(47.,28.)));
		// Lower lid margin and the softer, rounded inner corner. These
		// landmarks use the same coordinates on both sides of a blink.
		float x = side.x-33.8;
		float rim = side.y+6.3-.0118*x*x;
		float water = (1.-smoothstep(.2,.99,abs(rim)))*smoothstep(17.,23.,side.x)*
				(1.-smoothstep(40.,45.,side.x))*front;
		float duct = patch(side,vec2(18.7,-3.3),vec2(3.1,2.1))*front;
		float lid = patch(vec2(x,rim),vec2(.0,-1.34),vec2(12.,2.8))*front;
		float roots = .76+.154*sin(7.*x+.91*p.y+14.*grain.g+3.*mottling.g);
		pigment *= 1.+(.67*water+duct)*vec3(.17,-.071,-.124);
		pigment *= 1.+lid*vec3(.087,-.056,-.118)*roots;
		relief += .089*water+.09*duct+.099*lid*roots;
		cavity = max(.0,cavity-water-duct);
		gloss += .80*water+1.23*duct;
		if (female) {
			// A softly shaded lash bed. The bend follows the lid margin
			// in rest coordinates and travels with the skin during a blink.
			float arch = side.x-39.;
			float height = side.y-15.5+.010*arch*arch+.026*pow(max(0.,arch),2.);
			float roots_mask = patch(vec2(arch,height),vec2(-7.,0.),vec2(23.,3.7))*front;
			roots_mask *= 1.-smoothstep(50.,58.,side.x);
			pigment *= 1.-roots_mask*vec3(.39,.412,.45);
			// Stop the arc at the outer corner. Continuing the parabola
			// across the temple draws a false crease down the cheek.
			float eye = front*smoothstep(12.,18.,side.x)*(1.-smoothstep(41.,48.,side.x));
			float bend = side.y-2.27+.021*x*x+.014*x;
			float line = patch(vec2(x,bend),vec2(3.8,.22),vec2(16.87,1.90))*eye;
			float fold = patch(vec2(x,bend),vec2(.2,4.9),vec2(15.8,1.72))*eye;
			pigment *= 1.-line*vec3(.803,.832,.852)-fold*vec3(.211,.258,.28);
			pigment *= 1.-lid*vec3(.329,.396,.408);
			gloss += .48*water;
			relief += .17*lid;
			float fold_lower = patch(vec2(x,rim+.053*x),vec2(.4,-3.85),vec2(14.,.95))*eye;
			pigment *= 1.-.086*fold_lower;
			pigment *= 1.-water*vec3(.031,.084,.085);
			relief -= .14*fold_lower;
			gloss -= .56*line;
			cavity += .65*line;
		}
		if (scar > 0 && front > .5) {
			relief += healed_cut(p, pigment);
		}
	} else {
		outfit = clothing(UV2,COLOR,grain.g+mottling.b);
	}
	if (h < 1.55 && outfit.a == .0) {
		vec2 rest = vec2(side.x/350.0,1.0-(h-.1)/1.5);
		vec3 map = texture(anatomy,rest).rgb-.5;
		vec3 detail = texture(body_detail,rest).rgb;
		float towards = smoothstep(.535,.727,COLOR.g);
		float away = 1.0-smoothstep(.285,.475,COLOR.g);
		float arm = (1.-COLOR.b)*smoothstep(.824,.903,h)*(1.-smoothstep(1.37,1.51,h));
		towards = mix(towards,smoothstep(.494,.661,COLOR.g),arm);
		away = mix(away,1.-smoothstep(.37,.514,COLOR.g),arm);
		float legs = 1.-smoothstep(.69,.77,h);
		towards = mix(towards,smoothstep(.438,.58,COLOR.g),legs);
		away = mix(away,1.-smoothstep(.318,.444,COLOR.g),legs);
		float muscle = map.r*towards + map.g*away;
		float bone = map.b*mix(away,towards,step(.49,COLOR.g));
		// The height field must be continuous where the two projections meet.
		// A single texel step here becomes a bright line after differentiation.
		bone *= 1.0-smoothstep(1.515,1.549,h);
		float power = min(1.,definition)*(1.0-smoothstep(1.49,1.55,h))*smoothstep(.10,.22,h);
		float throat = smoothstep(1.388,1.446,h);
		if (female) {
			// Let the sculpt carry the silhouette at the neck and knee.
			bone *= 1.0-.55*throat;
			power *= .9-.21*legs-.31*throat;
		}
		float cut = (1.-detail.g/.75)*towards*power;
		float shading = bone*(.38+.31*throat) + muscle*power*.82;
		float limb = max(legs,arm);
		pigment *= 1.0+min(shading,.059)-(.81+.32*limb)*cut;
		// Warm the outside of the limbs and soften the light in the
		// creases where the arms and legs meet the body.
		float inner = 1.-smoothstep(42.,117.,side.x);
		float pocket = inner*legs + arm*(1.-smoothstep(172.,232.,side.x));
		pigment *= 1.-vec3(.052,.126,.184)*limb-vec3(.126,.184,.198)*pocket;
		pigment *= 1.0-vec3(.017,.048,.095)*power;
		cavity += .29*pocket;
		relief += bone*(3.25+3.1*throat) + muscle*power*(13.9+7.5*limb)-5.9*cut;
		cavity += cut;

		// Colour and surface relief share the same landmarks, even as the
		// shoulder and rib cage move relative to one another.
		vec2 local = vec2(side.x, h*1000.);
		vec2 navel = local-vec2(0.,1083.);
		navel.y += .035*navel.x*navel.x;
		float hollow = patch(navel,vec2(0.),vec2(10.2,7.25))*towards;
		float rim = patch(navel,vec2(0.,-4.),vec2(14.,9.))*towards;
		pigment *= 1.-hollow*vec3(.59,.77,.78);
		relief += 3.9*rim-6.1*hollow;
		cavity += hollow;
		if (!female) {
			vec2 center = (local-vec2(112.,1306.))*vec2(1.,1.16);
			float radius = length(center)+1.4*grain.b;
			float aureole = (1.-smoothstep(10.,17.,radius))*towards;
			float point = (1.-smoothstep(1.8,5.3,radius))*towards;
			pigment *= 1.-aureole*vec3(.225,.399,.381);
			relief += .88*aureole+2.83*point;
			cavity += .21*aureole;
			float strands = mix(detail.r,detail.b,step(0.,p.x));
			float growth = mix(towards,.82,limb)*smoothstep(.13,.25,h);
			float density = min(.69,.85*strands*growth);
			pigment = mix(pigment,swatch(hair.rgb)*.39,density);
			relief += .77*density;
			gloss -= .78*density;
		}

		// Sun exposure fades into the inner arms. Knuckles, elbows and
		// kneecaps have a little extra warmth and variation in roughness.
		float shoulder = patch(side, vec2(160.,-247.), vec2(132.,104.));
		cavity += patch(side,vec2(168.,-342.),vec2(33.,69.))*(1.-ao);
		float elbow = patch(side, vec2(262.,-574.), vec2(63.,67.));
		float knee = patch(side, vec2(105.,-1200.), vec2(59.,62.));
		float warm = .43*shoulder + elbow*(.28+.57*away) + .82*knee*towards;
		gloss -= (.74*knee+.43*elbow)*towards + .34*arm;
		cavity += .28*(knee + elbow)*towards;
		pigment *= 1.0-warm*vec3(.062,.156,.184);
		pigment *= 1.0 + grain.g*.067 + mottling.g*.061;
		float marks = spots(UV*591. + .275*mottling.rr);
		pigment *= 1.0-(.065+.297*freckles)*(.15+.85*shoulder)*marks*vec3(.33,.46,.54);

		// A shallow cephalic vein branches toward the elbow on lean arms.
		float x = side.x + 169.*(h-1.11) - 268. + 2.8*sin(39.*h)+1.2*sin(81.*h);
		float branch = (x+418.*(h-1.08))*.48;
		float vein = exp(-x*x/10.)+.77*exp(-branch*branch);
		float fork = x-19.+4.*sin(53.*h);
		vein += .71*exp(-fork*fork/6.)*(1.-smoothstep(1.016,1.105,h));
		vein *= arm*towards*smoothstep(.862,.965,h)*(1.-smoothstep(1.26,1.374,h));
		// Fade the lower leg branches before they reach the kneecap.
		float channel = side.x-102.+105.*(h-.345)+3.6*sin(43.*h+sign(p.x));
		float split = channel-8.+211.*(h-.328);
		vein += (.66*exp(-channel*channel/6.)+.42*exp(-split*split/5.))
				*towards*smoothstep(.165,.291,h)*(1.-smoothstep(.338,.468,h));
		vein *= smoothstep(.37,1.08,power);
		pigment *= 1.-vein*vec3(.097,.024,.021);
		relief += 2.24*vein;
		if (h < .15) {
			// Bind-space depth lets the tendons spread over the instep
			// and follow the toe hinge, even with a changing shoe size.
			float depth = (COLOR.g-.5)/3.;
			float dorsum = smoothstep(.018,.035,h)*(1.-smoothstep(.085,.15,h));
			dorsum *= smoothstep(.025,.088,depth);
			float tendon = (side.x-99.)/(9.5+37.*depth)-1.2*depth;
			float ridge = cos(TAU*tendon)*dorsum;
			pigment *= 1.+.055*ridge;
			relief += .85*ridge;
			pigment *= 1.-(1.-smoothstep(.0,.046,h))*vec3(.11,.193,.208);
		}
	}
	// Keep the nail beds in the skin shader, attached as each finger bends.
	if (outfit.a == .0 && (h < .12 || (h < .86 && COLOR.b < .09))) {
		float nail = smoothstep(.145,.53,COLOR.a);
		float edge = nail*(1.-nail);
		pigment *= mix(vec3(1.),vec3(1.09,.967,.989),nail);
		pigment = mix(pigment,vec3(.965,.764,.685),.48*nail);
		pigment *= 1.-.52*edge;
		gloss += nail;
		relief = mix(relief,.13,nail)-.4*edge;
	}
	// Soften the shadow falling from the jaw to the sternum. This stays
	// with the head's bind landmarks when the character or light moves.
	float chin = patch(side,vec2(0.,-149.),vec2(75.,86.))*smoothstep(.28,.65,COLOR.g);
	float neck = chin*(1.0-smoothstep(1.534,1.578,h));
	float beard_shadow = beard > 1 ? patch(side,vec2(15.,-174.),vec2(51.,56.))*smoothstep(.49,.65,COLOR.g) : .0;
	float shade = .509*neck + .251*beard_shadow + .17*patch(side,vec2(31.,-118.),vec2(32.,18.))*front;
	shade += .133*patch(side,vec2(43.,-107.),vec2(30.,17.))*smoothstep(.45,.74,COLOR.g);
	if (female) {
		// The underside of the jaw turns away from the sky before the
		// neck. Gate by bind depth so the shadow never coats the chin.
		float depth = (COLOR.g-.5)*333.33;
		float throat = smoothstep(-16.,34.,depth)*(1.-smoothstep(54.,92.,depth));
		float edge = p.y+120.-.31*side.x;
		float cast = patch(vec2(side.x,edge),vec2(19.,-5.),vec2(48.,27.));
		shade += .283*throat*cast-.244*neck;
		relief *= .76;
	}
	pigment *= vec3(1.)-shade*vec3(.87,1.05,1.12);
	float rough = .48-.070*gloss+.085*grain.b+.054*mottling.b+.035*smooth_lip;
	if (female) {
		rough += soft_skin*(.028-.017*grain.b-.009*mottling.b-.011*smooth_lip);
	}
	rough += .05*(1.-smoothstep(.33,.63,base_skin.r));
	if (outfit.a > 0.) {
		pigment = outfit.rgb;
		rough = outfit.a;
		ao = mix(ao,1.,.51);
		relief *= .48;
	}
	skin_area = 1.0-step(.1,outfit.a);
	float rain = mix(rain_film.x, rain_film.y, smoothstep(1.47,1.56,h)) * skin_area;
	if (rain_film.x > 0.) {
		// Form beads in skin UVs, so they follow the character through a
		// turn. Fade out subpixel highlights before they start to sparkle.
		vec2 cells = UV * vec2(98.,78.);
		vec3 seed = cell_noise(floor(cells));
		vec2 offset = fract(cells)-(.24 + .52*seed.xy);
		float radius = .072 + .087*seed.z;
		float close = 1.-smoothstep(.047,.23,length(fwidth(cells)));
		float bead = max(0.,1.-dot(offset,offset)/(radius*radius))*close;
		float upward = (INV_VIEW_MATRIX * vec4(NORMAL,0.)).y;
		rain *= clamp(.79+.23*upward+.36*mottling.g+.15*grain.r+.49*bead,0.,1.);
		relief = relief*(1.-.33*rain) + .36*rain*bead;
	}
	// Surface gradient in view space, independent of UV island rotation and scale.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 du = cross(dy,NORMAL);
	vec3 dv = cross(NORMAL,dx);
	float det = dot(dx,du);
	vec3 grad = (dFdx(relief)*du + dFdy(relief)*dv)*.001;
	NORMAL = normalize(NORMAL - grad*sign(det)/max(1e-10,abs(det)));
	ALBEDO = pigment * mix(vec3(.32,.213,.18),vec3(1.0),ao);
	float damp = max(rain, leg_film(h, grain.r + .5));
	ALBEDO *= 1. - .21 * damp;
	ROUGHNESS = mix(rough, .28, damp);
	// Allow headroom for the sky, direct light and specular response together.
	float diffuse = mix(.897,.767,smoothstep(.46,1.,base_skin.r));
	ALBEDO = albedo_from_swatch(ALBEDO * mix(.91,diffuse,skin_area));
	SPECULAR = .21 + .15*rain;
	sheen = (1.-.81*neck)*(1.-.21*smooth_lip)*mix(.16,1.,ao)*mix(.33,1.,skin_area);
	sheen *= 1. + .53*damp + .32*rain;
	sheen *= (1.-clamp(cavity,0.,.97))*mix(.69,1.,smoothstep(.19,.62,base_skin.r));
	if (female) {
		sheen *= 1.-.36*skin_area+.091*soft_skin+.41*smooth_lip;
	}
}

// A small, warm wrap at grazing angles and two widths of specular reflection.
// Works in the Compatibility renderer, including levels without an environment.
void light() {
	float nl = dot(NORMAL,LIGHT);
	float nv = max(.01,dot(NORMAL,VIEW));
	vec3 half_vector = normalize(LIGHT+VIEW);
	float nh = max(.0,dot(NORMAL,half_vector));
	float vh = max(.0,dot(VIEW,half_vector));
	vec3 radiance = LIGHT_COLOR * (ATTENUATION/PI);
	vec3 wrap = skin_area * vec3(.177,.096,.065);
	vec3 diffuse = max(vec3(0.),(vec3(nl)+wrap)/(1.+wrap));
	// Soften the terminator over the face. Red light travels a little
	// farther through skin than green or blue light.
	if (soft_skin > 0.) {
		vec3 spread = vec3(.148,.107,.081);
		vec3 scattered = .5*(nl+sqrt(nl*nl+spread));
		diffuse = mix(diffuse,scattered*.975,soft_skin*.62);
	}
	DIFFUSE_LIGHT += radiance*diffuse;
	float a = ROUGHNESS*ROUGHNESS;
	float a2 = a*a;
	float width = max(.01,1.0+(a2-1.0)*nh*nh);
	float distribution = a2/(width*width);
	float grazing = pow(1.0-vh,5.0);
	float fresnel = mix(.049,.361,grazing);
	float visibility = max(.0,nl) / ((nv+.21)*(max(.0,nl)+.21));
	float spec = fresnel*visibility*(.25*distribution+.45*pow(nh,13.));
	// Only lights behind the silhouette pick up the soft, fine hairs on skin.
	float edge = skin_area * smoothstep(.27,.72,-dot(VIEW,LIGHT));
	float fuzz = .42 * edge * pow(1.-clamp(nv,.0,1.),3.1) * smoothstep(-.16,.52,nl);
	SPECULAR_LIGHT += radiance*sheen*(min(.86,spec)+fuzz);
}
