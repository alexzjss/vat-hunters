shader_type spatial;
// Vidro trincado: teias que crescem com o estrago, a partir de três batidas.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float level : hint_range(0.0, 1.0) = 0.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	float line = 0.0;
	vec2 p = UV * vec2(2.4, 1.0);
	for (int i = 0; i < 3; i++) {
		float on = smoothstep(float(i) * 0.27 + 0.2, float(i) * 0.27 + 0.45, level);
		vec2 centre = vec2(0.5 + 1.5 * hash(float(i) * 7.1 + 1.0), 0.25 + 0.5 * hash(float(i) * 3.3 + 2.0));
		vec2 q = p - centre;
		float r = length(q);
		float a = atan(q.y, q.x) + 0.18 * sin(r * 13.0 + float(i)) + 0.05 * sin(r * 41.0);
		float spokes = 13.0;
		float k = floor(a / TAU * spokes);
		float f = abs(fract(a / TAU * spokes) - 0.5 - 0.3 * (hash(k + float(i) * 19.0) - 0.5));
		float reach = on * (0.18 + 0.75 * hash(k * 3.7 + float(i) * 5.0));
		float width = 0.0016 + 0.0018 * (1.0 - r / max(reach, 0.01));
		line = max(line, step(r, reach) * (1.0 - smoothstep(width * 0.5, width, f * TAU / spokes * r)));
		float ring = abs(r - (0.045 + 0.05 * hash(floor(a * 2.6) + float(i))) * on);
		line = max(line, on * (1.0 - smoothstep(0.0012, 0.003, ring)) * 0.8);
		line = max(line, on * (1.0 - smoothstep(0.0, 0.03, r)) * 0.5);
	}
	ALBEDO = vec3(0.78, 0.83, 0.86);
	ALPHA = line * 0.55;
}
