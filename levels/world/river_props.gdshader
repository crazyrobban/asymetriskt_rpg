shader_type spatial;
#include "waterline.gdshaderinc"

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	clip_submerged(CAMERA_VISIBLE_LAYERS, height);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.93;
}
