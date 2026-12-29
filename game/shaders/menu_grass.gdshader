shader_type spatial;
// Tufos de lâminas finas, iluminados como o chão para não virarem riscos pretos.
render_mode cull_disabled, specular_disabled, alpha_to_coverage;

varying float shade;

void vertex() {
	float tip = 1.0 - UV.y;
	shade = fract(sin(NODE_POSITION_WORLD.z * 3.1 + VERTEX.x * 2.0 + MODEL_MATRIX[3].x * 7.3) * 43.7);
	VERTEX.x += sin(TIME * 2.4 + MODEL_MATRIX[3].z + MODEL_MATRIX[3].x * 3.0) * 0.07 * tip * tip;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float cell = UV.x * 17.0;
	float seed = fract(sin(floor(cell) * 91.7) * 437.5);
	float tall = 0.3 + 0.7 * seed;
	float height = (1.0 - UV.y - (1.0 - tall) * 0.15) / tall;
	float bend = (seed - 0.5) * 2.8 * height * height;
	// Borda da lâmina com a largura de um pixel, para o MSAA ter o que suavizar.
	float inside = 0.26 * (1.0 - height) - abs(fract(cell) - 0.5 - bend);
	float edge = max(fwidth(cell), 0.001);
	ALPHA = height > 1.0 ? 0.0 : clamp(inside / edge + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(512.0);
	ALBEDO = mix(vec3(0.05, 0.065, 0.02), mix(vec3(0.2, 0.25, 0.07), vec3(0.4, 0.3, 0.11), shade), clamp(height, 0.0, 1.0));
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	BACKLIGHT = vec3(0.12, 0.1, 0.03);
	ROUGHNESS = 1.0;
}
