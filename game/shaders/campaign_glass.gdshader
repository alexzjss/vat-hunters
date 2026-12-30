shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// O para-brisa por dentro: a névoa que encosta, a condensação e os arranhões de fora.

uniform vec3 tint : source_color = vec3(0.3, 0.35, 0.42);
uniform float creep = 0.0;
uniform float breath = 0.0;
uniform int claws = 0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.13 + 5.1; a *= 0.5; }
	return v;
}

// Quatro riscos paralelos, tortos, mais fundos no meio.
float claw(vec2 uv, vec2 at, float tilt, float seed) {
	vec2 d = uv - at;
	d.x *= 2.4;
	d = mat2(vec2(cos(tilt), -sin(tilt)), vec2(sin(tilt), cos(tilt))) * d;
	float cut = 0.0;
	for (int i = 0; i < 4; i++) {
		float x = d.x - (float(i) - 1.5) * 0.085 - (noise(vec2(d.y * 5.0 + float(i) * 7.0, seed)) - 0.5) * 0.035;
		float reach = 0.24 + 0.09 * hash(vec2(float(i), seed));
		float body = smoothstep(reach, reach * 0.35, abs(d.y + 0.03 * float(i)));
		// Fino nas pontas, falhado onde a garra pulou.
		float wide = 0.0012 + 0.0032 * body * (0.5 + 0.5 * noise(vec2(d.y * 23.0, float(i) + seed)));
		float skip = smoothstep(0.16, 0.42, noise(vec2(d.y * 38.0, seed + float(i) * 3.0)) + body * 0.35);
		float hair = 0.35 * smoothstep(0.0016, 0.0004, abs(x - 0.011 - 0.004 * noise(vec2(d.y * 31.0, seed))));
		cut = max(cut, body * skip * max(smoothstep(wide * 1.7, wide * 0.5, abs(x)), hair));
	}
	return cut;
}

void fragment() {
	vec2 uv = UV;
	float drift = fbm(uv * vec2(5.0, 2.6) + vec2(TIME * 0.035, -TIME * 0.02));
	float edge = min(min(uv.x, 1.0 - uv.x) * 1.7, min(uv.y, 1.0 - uv.y));
	// A névoa vem das bordas para o meio, em línguas.
	float mist = smoothstep(0.0, 0.32, creep * 0.95 - edge + (drift - 0.5) * 0.42) * creep;
	// Condensação: granulada, com gotas que escorreram.
	float beads = 0.75 + 0.25 * noise(uv * vec2(420.0, 190.0));
	float run = smoothstep(0.93, 0.99, noise(vec2(uv.x * 46.0, 3.0))) * smoothstep(0.1, 0.5, uv.y);
	float wet = breath * beads * (0.62 + 0.38 * fbm(uv * 7.0)) * (1.0 - 0.75 * run);
	float cut = 0.0;
	if (claws > 0) cut = max(cut, claw(uv, vec2(0.30, 0.46), 0.42, 1.0));
	if (claws > 1) cut = max(cut, claw(uv, vec2(0.60, 0.52), -0.30, 4.0));
	if (claws > 2) cut = max(cut, claw(uv, vec2(0.80, 0.38), 0.75, 9.0));
	// Some antes da borda da peça, para não riscar o teto.
	float veil = max(mist * 0.92, wet * 0.86) * smoothstep(0.02, 0.2, uv.y) * smoothstep(0.0, 0.05, min(uv.x, 1.0 - uv.x));
	// O risco lasca o vidro: claro na lasca, limpo no fundo.
	ALBEDO = mix(tint * (0.85 + 0.3 * drift), vec3(0.90, 0.94, 0.97) * (0.16 + 1.1 * max(tint.r, tint.b)), cut);
	ALPHA = mix(veil, 0.8, cut);
}
