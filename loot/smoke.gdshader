shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz) * (1.45 - COLOR.a * .78);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*size, INV_VIEW_MATRIX[1]*size,
			INV_VIEW_MATRIX[2]*size, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV - .5;
	float eddy = texture(clouds, UV*.87 + vec2(COLOR.a*.31, TIME*.18)).r;
	ALBEDO = COLOR.rgb * (.48 + .42*eddy);
	ALPHA = COLOR.a * .66 * (1. - smoothstep(.14,.46,length(p) + .36*(.51-eddy)));
}
