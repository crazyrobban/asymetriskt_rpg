// Garments share their dye material, but each wearer has independent shelter.
instance uniform float rain_wetness : instance_index(6) = 0.0;

void wet_cloth(inout vec3 fabric, inout float rough, inout float spec, float metal, float up) {
	float film = rain_wetness * (.74 + .26 * smoothstep(-.35, .63, up));
	fabric *= 1. - film * mix(.39, .13, metal);
	rough = mix(rough, max(.24, rough * .45), film);
	spec = mix(spec, .51, film);
}
