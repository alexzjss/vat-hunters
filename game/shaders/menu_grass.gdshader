shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

void vertex() {
	float tip = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 7.0 + NODE_POSITION_WORLD.z + VERTEX.z * 9.0) * 0.06 * tip;
}

void fragment() {
	float blade = fract(UV.x * 9.0);
	float tall = 0.35 + 0.65 * fract(sin(floor(UV.x * 9.0) * 91.7) * 437.5);
	if (abs(blade - 0.5) > (UV.y - (1.0 - tall)) * 0.45) discard;
	ALBEDO = mix(vec3(0.19, 0.13, 0.045), vec3(0.035, 0.035, 0.015), UV.y);
}
