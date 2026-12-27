shader_type spatial;
render_mode cull_disabled;

varying vec3 needle_position;

float hash_cell(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float needle_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	needle_position = VERTEX;
	vec2 root = MODEL_MATRIX[3].xz;
	float height = clamp(VERTEX.y, 0.0, 1.0);
	float gust = sin(TIME * 0.84 + dot(root, vec2(0.11, 0.17)));
	float flutter = sin(TIME * 1.6 + VERTEX.y * 12.0 + root.x * 0.35);
	VERTEX.xz += vec2(0.005, -0.0027) * (gust + flutter * 0.35) * height * height;
}

void fragment() {
	vec2 detail = needle_position.xz * 115.0 + needle_position.y * vec2(34.0, -77.0);
	float grain = needle_noise(detail);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = mix(0.80, 0.95, grain);
	AO = mix(0.80, 1.0, smoothstep(0.10, 0.78, grain));
	BACKLIGHT = vec3(0.010, 0.021, 0.016);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	SSS_STRENGTH = 0.38;
	SSS_TRANSMITTANCE_COLOR = vec4(0.12, 0.23, 0.14, 0.72);
	SSS_TRANSMITTANCE_DEPTH = 0.45;
	SSS_TRANSMITTANCE_BOOST = 0.35;
#endif
}
