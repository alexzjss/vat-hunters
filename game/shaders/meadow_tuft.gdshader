shader_type spatial;
render_mode cull_disabled;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float gust = sin(dot(root, vec2(0.62, 0.38)) - TIME * 1.62);
	float flutter = sin(TIME * 2.4 + dot(root, vec2(1.17, -0.93)) + VERTEX.x * 12.0);
	VERTEX.xz += vec2(0.20, 0.10) * (gust * 0.78 + flutter * 0.22) * pow(UV.y, 2.0);
}

void fragment() {
	float rib = 1.0 - smoothstep(0.03, 0.36, abs(UV.x - 0.5));
	ALBEDO = COLOR.rgb * mix(0.79, 1.10, rib);
	BACKLIGHT = ALBEDO * (0.16 + 0.20 * UV.y);
	ROUGHNESS = mix(0.93, 0.69, rib);
	AO = mix(0.52, 1.0, UV.y);
}
