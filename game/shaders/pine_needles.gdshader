shader_type spatial;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
render_mode cull_disabled, alpha_to_coverage_and_one;
#else
render_mode cull_disabled;
#endif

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
	float radial = abs(UV.x * 2.0 - 1.0);
	float seed = COLOR.a * 19.3;
	float envelope = 1.0 - smoothstep(0.57, 1.0, UV.y) * 0.93;
	float curve = radial * (0.14 + UV.y * 0.18 + COLOR.a * 0.07) + radial * radial * 0.15;
	float rows = (UV.y - curve) * (18.0 + seed * 0.25) + 0.22 * sin(UV.y * 43.0 + seed) * radial;
	float row = floor(rows);
	float variation = hash_cell(vec2(row + seed, step(0.5, UV.x)));
	float taper = max(0.11, 0.39 - 0.26 * radial + 0.10 * variation);
	float needle = taper - abs(fract(rows + variation * 0.23) - 0.5);
	float mask = min(needle, envelope * (0.38 + 0.60 * variation) - radial);
	mask = max(mask, min(0.13 - radial, 0.94 - UV.y));
	mask = min(mask, UV.y - radial * 0.10);
	float aa = max(fwidth(mask), 0.014);
	ALPHA = smoothstep(-aa, aa, mask);
	ALPHA_SCISSOR_THRESHOLD = 0.38;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	ALPHA_ANTIALIASING_EDGE = 0.48;
	ALPHA_TEXTURE_COORDINATE = UV;
#endif
	vec2 detail = needle_position.xz * 115.0 + needle_position.y * vec2(34.0, -77.0);
	float grain = needle_noise(detail);
	ALBEDO = COLOR.rgb * mix(0.60, 1.15, variation) * mix(0.76, 1.0, radial);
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
