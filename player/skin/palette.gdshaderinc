// Author the tints, pigment ratios and cloth trims in the same colour space
// as the character swatches. Compatibility renders in sRGB. Forward+ and
// Mobile supply linear source_color inputs and expect linear albedo.
vec3 swatch(vec3 color) {
	if (OUTPUT_IS_SRGB) {
		return color;
	}
	return mix(12.92*color, 1.055*pow(max(color, vec3(0.)), vec3(1./2.4))-.055,
			step(vec3(.0031308), color));
}

vec3 albedo_from_swatch(vec3 color) {
	if (OUTPUT_IS_SRGB) {
		return color;
	}
	return mix(color/12.92, pow(max((color+.055)/1.055, vec3(0.)), vec3(2.4)),
			step(vec3(.04045), color));
}
