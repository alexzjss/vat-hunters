shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

uniform bool swept = false;
uniform vec4 tint : source_color = vec4(0.31, 0.41, 0.43, 1.0);

float specks(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 edge = min(UV, 1.0 - UV);
	float grit = specks(floor(UV * vec2(650.0, 270.0)));
	float boundary = 1.0 - smoothstep(0.004, 0.11 + grit * 0.055, min(edge.x, edge.y));
	float grime = (0.15 + 0.32 * boundary) * (0.44 + 0.56 * grit);
	if (swept) {
		vec2 pivot = (UV - vec2(0.46, -0.23)) * vec2(1.6, 1.0);
		float radius = length(pivot);
		float cleared = smoothstep(0.34, 0.39, radius) * (1.0 - smoothstep(0.93, 0.97, radius));
		grime *= mix(1.0, 0.39, cleared);
		grime += 0.11 * exp(-pow((radius - 0.963) * 112.0, 2.0));
	}
	float cos_theta = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fresnel = 0.04 + 0.96 * pow(1.0 - cos_theta, 5.0);
	ALBEDO = mix(tint.rgb, vec3(0.28, 0.24, 0.18), grime);
	ROUGHNESS = mix(0.12, 0.65, grime);
	SPECULAR = 0.5;
	ALPHA = clamp(0.13 + fresnel * 0.71 + grime * 0.48, 0.0, 0.93);
}
