shader_type canvas_item;
// Ceder aquece a vista e fecha a borda; a névoa do vidro é o aviso dela. Não lê a tela: em
// OpenGL Compatibility a leitura numa camada por cima do 3D voltou preta.
uniform float warm = 0.0;
uniform float fog = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec4 over(vec4 top, vec4 under) {
	float a = top.a + under.a * (1.0 - top.a);
	return vec4((top.rgb * top.a + under.rgb * under.a * (1.0 - top.a)) / max(a, 0.0001), a);
}

void fragment() {
	vec2 from = (UV - 0.5) * vec2(1.25, 1.0);
	float drift = noise(UV * 2.5 + TIME * 0.12) * 0.16;
	float edge = smoothstep(mix(1.05, 0.34, warm), mix(1.25, 0.8, warm), length(from) * 1.35 + drift * warm);
	vec4 amber = vec4(0.62, 0.34, 0.11, warm * (0.2 + drift * 0.5));
	// Embaçado nos cantos de cima, mais do lado dela.
	float breath = noise(UV * vec2(7.0, 5.0) + TIME * 0.03) * 0.5 + noise(UV * 17.0) * 0.25;
	float damp = fog * smoothstep(0.5, 1.0, UV.x * 0.55 + (1.0 - UV.y) * 0.42 + breath * 0.28 - 0.1);
	vec4 out_color = over(vec4(0.16, 0.19, 0.22, damp * 0.42), amber);
	COLOR = over(vec4(0.03, 0.012, 0.004, edge * warm * 0.96), out_color);
}
