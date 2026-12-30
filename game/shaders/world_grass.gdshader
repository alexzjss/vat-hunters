shader_type spatial;
// Tufos de lâminas finas, na cor do chão em que nascem.
render_mode cull_disabled, alpha_to_coverage;

varying float shade;
varying float fade;

void vertex() {
	float tip = 1.0 - UV.y;
	vec3 root = MODEL_MATRIX[3].xyz;
	shade = fract(sin(dot(root.xz, vec2(3.1, 7.3)) + VERTEX.x * 2.0) * 43.7);
	fade = 1.0 - smoothstep(30.0, 46.0, distance(root, INV_VIEW_MATRIX[3].xyz));
	VERTEX.y *= fade;
	VERTEX.x += sin(TIME * 1.9 + root.z + root.x * 3.0) * 0.06 * tip * tip;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float cell = UV.x * 29.0;
	float seed = fract(sin(floor(cell) * 91.7) * 437.5);
	float tall = 0.3 + 0.7 * seed;
	float height = (1.0 - UV.y - (1.0 - tall) * 0.15) / tall;
	float bend = (seed - 0.5) * 3.6 * height * height;
	float inside = 0.26 * (1.0 - height) - abs(fract(cell) - 0.5 - bend);
	float edge = max(fwidth(cell), 0.001);
	ALPHA = height > 1.0 ? 0.0 : clamp(inside / edge + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(512.0);
	vec3 tip = mix(vec3(0.2, 0.215, 0.12), vec3(0.42, 0.37, 0.23), shade);
	ALBEDO = mix(vec3(0.1, 0.105, 0.062), tip, clamp(height, 0.0, 1.0));
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	BACKLIGHT = vec3(0.05, 0.05, 0.02);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
