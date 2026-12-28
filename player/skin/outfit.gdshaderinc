// Distances use the shared bind pose. Trims continue across the seams between
// the neck, sleeves, gloves and belt even when one side is a replacement mesh.
uniform bool shirt;
uniform bool pants;
uniform bool gloves;
uniform bool boots;

float piping(float d, float half_width) {
	float aa = max(.00025, fwidth(d)*.48);
	return 1.0-smoothstep(half_width-aa,half_width+aa,abs(d));
}

vec4 clothing(vec2 rest, vec4 regions, float grain) {
	float x = abs(rest.x-.5);
	float h = rest.y;
	float front = smoothstep(.49,.81,regions.g);
	bool arm = regions.b < .46 && h < 1.418;
	vec3 gold = vec3(.805,.586,.302);
	vec3 leather = vec3(.292,.154,.092);
	vec3 fabric = vec3(.53,.307,.176);
	vec3 color = vec3(0.);
	float edge = 0.0;
	float rough = .82;
	if (boots && !arm && h < .231) {
		color = leather;
		edge = piping(h-.218,.0031);
	} else if (gloves && arm && h < .968) {
		color = leather * (.91+.24*step(.865,h));
		edge = piping(h-.951,.004) + piping(h-.882,.002);
		rough = .61;
	} else if (shirt && (arm || h > .995) && h > .913) {
		float collar = 1.511-.031*front*exp(-x*x/.002)+.025*smoothstep(.072,.144,x)-h;
		if (collar < 0.0) {
			return vec4(0.);
		}
		float seam = x-.014-.013*smoothstep(1.331,1.488,h);
		float opening = smoothstep(.6,.95,front) * smoothstep(1.293,1.321,h);
		float placket = opening * (1.-smoothstep(.0,.004,seam));
		float cuff = float(arm && h < 1.007);
		float hem = float(!arm && h < 1.037);
		color = mix(fabric,leather,max(placket,max(cuff,hem)));
		color *= 1.-.22*piping(seam+.009,.005)*placket;
		color = mix(color,leather,1.-smoothstep(.021,.026,collar));
		edge = piping(collar-.014,.0021) + piping(seam-.004,.0016)*opening;
		if (placket > .0) {
			float lace = abs(mod(h-.007,.046)-.023)-.84*x;
			edge += .84*piping(lace,.002)*placket;
		}
		if (arm) {
			edge += piping(h-.996,.0024)+piping(h-.982,.0016);
		} else {
			edge += piping(h-1.026,.002);
		}
	} else if (!arm && pants && h < 1.042) {
		color = vec3(.365,.218,.14);
		float band = float(h > .966);
		color = mix(color,leather,band);
		edge = piping(h-.971,.0021);
		color *= 1.-.21*piping(h-.979,.004);
	} else if (!arm) {
		float hem = .726-.005*cos((x-.095)*29.0);
		float waist = 1.022-.016*front+.054*x;
		vec3 dye = swatch(cloth.rgb);
		if (female) {
			// Follow the hip line and compensate for the rise at the inseam.
			hem = .765+.008*smoothstep(.01,.152,x);
			waist = 1.024-.012*front+.012*smoothstep(.02,.117,x);
			dye = dye*.83 + vec3(.042,.012,.014);
		}
		if (h > hem && h < waist) {
			// A turned hem, doubled waistband and stitched front panels.
			float panel = x-.052+.032*(1.-smoothstep(.829,.926,h));
			float seam = front*smoothstep(.839,.889,h)*(1.-smoothstep(.959,.977,h));
			float stitch = .5+.5*sin(h*1084.);
			float line = seam*(piping(panel,.0011)+.53*piping(x,.0014));
			float trim = piping(h-hem-.014,.011)+piping(waist-h-.021,.019);
			color = dye*vec3(.756,.692,.738)*(.86+.14*smoothstep(hem,hem+.068,h));
			if (female) {
				// A flat seam joins the back panels below the waistband.
				float back = (1.-smoothstep(.24,.45,regions.g)) * smoothstep(.042,.069,waist-h);
				line += back * piping(x,.0015);
				color *= 1.+.21*back*piping(x-.0037,.0011)*stitch;
			}
			color *= 1.-.20*trim-.33*line;
			color *= .88+.12*smoothstep(.0,.049,abs(panel));
			color *= 1.+.39*seam*piping(panel-.0033,.0013)*stitch;
			edge = piping(h-hem-.012,female ? .0023 : .0035)+piping(waist-h-.010,.0026);
			edge += .76*piping(waist-h-.035,.0023);
			rough = .70;
		} else if (female && h > 1.16) {
			float rise = smoothstep(.40,.64,regions.g);
			float top = mix(1.333,1.344,rise)+.016*smoothstep(.04,.115,x)-.047*smoothstep(.14,.184,x);
			float strap = abs(regions.a-.5)/3.;
			// Round the transition where each shoulder strap meets the panel.
			float band = min(.017-strap,1.555-h);
			float join = max(.0,.028-abs(top-h-band));
			float lower = h-1.209+.021*smoothstep(.072,.18,x);
			float panel = min(lower,max(top-h,band)+.25*join*join/.028);
			if (panel < 0.) {
				return vec4(0.);
			}
			color = dye*(.71+.14*smoothstep(.0,.018,panel));
			color *= .79+.21*smoothstep(.025,.031,lower);
			edge = piping(panel-.006,.0025)+piping(lower-.025,.0021);
		} else {
			return vec4(0.);
		}
	} else {
		return vec4(0.);
	}
	if (!arm && (shirt || pants) && abs(h-.997) < .024) {
		float buckle = max(x-.032,abs(h-.997)-.017);
		edge += front*(piping(buckle,.0036)+piping(h-.997,.002)*step(x,.029));
	}
	color = mix(color,gold,min(1.,edge)*.87)*(1.+grain*.18);
	return vec4(color,rough-.18*min(1.0,edge));
}
