// Embroidery is laid out in the flat pattern, so stitches move and
// gather with the simulated fabric. Dimensions are fractions of a drop.
float thread_line(vec2 p, vec2 a, vec2 b, float weight, float aa) {
	vec2 ab = b - a;
	vec2 relative = p - a;
	vec2 d = relative - ab * clamp(dot(relative, ab) / dot(ab, ab), 0., 1.);
	return rule(length(d), weight, aa);
}

float lozenge(vec2 p, float size, float width, float aa) {
	return rule(abs(p.x) + abs(p.y)*.76 - size, width, aa);
}

float feather(vec2 p, float aa) {
	p.x = abs(p.x);
	float stem = max(p.x-.008, abs(p.y-.01)-.164);
	float tip = (p.x+abs(p.y+.195))-.022;
	float d = min(stem, tip);
	for (int i=0; i<4; i++) {
		float h = p.y+.04-float(i)*.054;
		float x = p.x-.018;
		float bar = abs(h+.86*x)-.014;
		d = min(d, max(bar, max(-x, x-.092+.016*abs(float(i)-1.))));
	}
	return 1.-smoothstep(-aa,aa,d);
}

float march_cross(vec2 p, float aa) {
	vec2 q = abs(p);
	vec2 side = vec2(min(q.x,q.y),max(q.x,q.y));
	float arm = max(side.x-.017-.032*pow(min(1.,side.y/.133),2.),side.y-.133);
	float inset = max(side.x-.004-.018*smoothstep(.078,.132,side.y),side.y-.126);
	float cross_stitch = 1.-smoothstep(-aa,aa,max(arm,-inset));
	float boss = rule(length(q)-.032,.006,aa);
	float nail = rule(length(q-.085),.009,aa);
	return max(max(cross_stitch,boss),nail);
}

float scales_mark(vec2 p, float aa) {
	// Three staggered rows like the lapped scales on the coat.
	float mark = .0;
	for (int i=0; i<3; i++) {
		float offset = .088-.044*float(i);
		vec2 q = abs(p-vec2(.0,.082*float(i)-.098));
		q.x = abs(q.x-offset);
		if (i == 0) q.x = min(q.x,abs(p.x));
		float toe = max(q.x-.036,length(vec2(q.x,q.y*.74))-.042);
		mark = max(mark,rule(toe,.004,aa));
		mark = max(mark,rule(length(vec2(q.x-.015,p.y+.12-.082*float(i))),.006,aa));
	}
	return mark;
}

// A five-petal mon, echoing the badge on the helmet.
float blossom(vec2 p, float aa) {
	float r = length(p);
	float a = mod(atan(p.x, -p.y+.00001) + PI*.2, TAU*.2) - PI*.2;
	vec2 q = r * vec2(sin(a),cos(a));
	float notch = .019*max(0.,1.-abs(q.x)/.011);
	float petal = length((q-vec2(0.,.079))*vec2(1.34,1.))-.054 + notch;
	float silk = 1.-smoothstep(-aa,aa,petal);
	silk *= 1.-thread_line(q,vec2(0.,.02),vec2(0.,.076),.004,aa);
	float circle = rule(r-.156,.005,aa) + rule(r-.167,.0018,aa);
	return max(circle,max(silk,rule(r-.019,.004,aa)));
}

float citadel(vec2 p, float aa) {
	p.x = abs(p.x);
	float outer = thread_line(p,vec2(0.,.157),vec2(.139,.031),.008,aa);
	float inner = thread_line(p,vec2(0.,.119),vec2(.125,.013),.003,aa);
	float wall = max(p.x-.086,abs(p.y+.031)-.092);
	float crenel = max(.026-abs(p.x-.048),p.y+.092);
	float gate = max(p.x-.027,-.004-p.y);
	gate = min(gate,length(p-vec2(0.,-.008))-.027);
	float tower = 1.-smoothstep(-aa,aa,max(max(wall,-crenel),-gate));
	tower *= 1.-rule(p.y+.068,.004,aa);
	tower *= 1.-rule(p.x-.054,.007,aa)*rule(p.y+.023,.016,aa);
	return max(max(outer,inner),tower);
}

float sun(vec2 p, float rays, float radius, float aa) {
	float r = length(p);
	float angle = atan(p.x,p.y+.00001)*rays;
	float a = abs(mod(angle+PI,TAU)-PI);
	float beat = cos(floor(angle/TAU+.5)*PI);
	float reach = radius*(.86+.14*beat);
	float triangle = (a*.23+.88*r/reach-1.)*reach;
	float ray = 1.-smoothstep(-aa,aa,triangle);
	ray *= smoothstep(.19*radius-aa,.19*radius+aa,r);
	return max(ray,rule(r-.171*radius,.004,aa));
}

float stars(vec2 p, float aa) {
	vec2 moon = p+vec2(.044,.014);
	float d = max(length(moon)-.109,-length(moon-vec2(.042,-.028))+.099);
	float silk = 1.-smoothstep(-aa,aa,d);
	silk = max(silk,sun(p-vec2(.049,-.044),8.,.094,aa));
	silk = max(silk,sun(p-vec2(.11,.072),4.,.033,aa));
	silk = max(silk,sun(p-vec2(-.04,-.163),4.,.026,aa));
	silk = max(silk,rule(length(p)-.188,.003,aa));
	return max(silk,lozenge(p-vec2(0.,.206),.022,.005,aa));
}

// A carpenter's chevron over the three rivets of a coat of plates.
float rivets(vec2 p, float aa) {
	p.x = abs(p.x);
	float roof = thread_line(p,vec2(0.,-.124),vec2(.144,.012),.013,aa);
	float seam = thread_line(p,vec2(0.,-.079),vec2(.129,.042),.004,aa);
	float disk = min(length(p-vec2(.066,.077)),length(p-vec2(0.,.015)));
	return max(max(roof,seam),max(rule(disk-.024,.004,aa),rule(disk,.014,aa)));
}

// A warded key, stitched in two thicknesses of linen thread.
float key_mark(vec2 p, float aa) {
	vec2 q = vec2(p.x-p.y,p.y+p.x)*.7071;
	float bow = rule(length(q+vec2(.0,.093))-.057,.009,aa);
	float stem = thread_line(q,vec2(.0,-.035),vec2(.0,.142),.010,aa);
	float bit = thread_line(q,vec2(.0,.078),vec2(.058,.078),.009,aa);
	bit = max(bit,thread_line(q,vec2(.0,.119),vec2(.05,.119),.009,aa));
	float ward = thread_line(q,vec2(-.024,.0),vec2(.024,.0),.007,aa);
	return max(max(ward,bit),max(bow,stem));
}

float insignia(vec2 p, float aa) {
	if (family == 0 || abs(p.y) > .3 || abs(p.x) > .25) {
		return 0.;
	}
	float r = length(p);
	switch (family) {
		case 1: return max(feather(p,aa),lozenge(p+vec2(0.,.021),.203,.0024,aa));
		case 2: return max(march_cross(p,aa),rule(r-.17,.0035,aa));
		case 3: return scales_mark(p,aa);
		case 4: return blossom(p,aa);
		case 5: return max(citadel(p,aa),lozenge(p,.204,.0045,aa));
		case 6: return max(sun(p,12.,.188,aa),rule(r-.12,.004,aa));
		case 8: return rivets(p,aa);
		case 9: return key_mark(p,aa);
		case 7: return stars(p,aa);
		default: return 0.;
	}
}
