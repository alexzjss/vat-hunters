shader_type canvas_item;
// Ceder aquece e amolece a estrada e fecha a borda; a névoa do vidro é o aviso dela.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float warm = 0.0;
uniform float fog = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 from = (SCREEN_UV - 0.5) * vec2(1.25, 1.0);
	float edge = smoothstep(mix(0.95, 0.3, warm), mix(1.1, 0.72, warm), length(from) * 1.35);
	vec3 seen = textureLod(screen, SCREEN_UV, warm * 1.1 + edge * warm * 2.5).rgb;
	float light = dot(seen, vec3(0.3, 0.55, 0.15));
	seen = mix(seen, vec3(1.18, 0.86, 0.5) * (light * 1.25 + 0.018), warm * 0.72);
	seen *= 1.0 - edge * warm * 0.9;
	// Embaçado nos cantos de cima, mais do lado dela.
	float breath = noise(SCREEN_UV * vec2(7.0, 5.0) + TIME * 0.03) * 0.5 + noise(SCREEN_UV * 17.0) * 0.25;
	float damp = fog * smoothstep(0.42, 0.95, SCREEN_UV.x * 0.55 + (1.0 - SCREEN_UV.y) * 0.42 + breath * 0.28 - 0.1);
	COLOR = vec4(mix(seen, vec3(0.27, 0.31, 0.35) * (0.25 + light), damp * 0.55), 1.0);
}
