shader_type spatial;
// Mostrador antigo: escala clara, ponteiro laranja. `kind` 0 velocidade, 1 gasolina.
render_mode cull_disabled;

uniform float value = 0.0;
uniform int kind = 0;
uniform float glow = 0.0;

float box_line(vec2 p, vec2 dir, float from, float to, float width) {
	float along = dot(p, dir);
	float off = abs(dot(p, vec2(-dir.y, dir.x)));
	float soft = fwidth(off);
	return step(from, along) * step(along, to) * (1.0 - smoothstep(width - soft, width + soft, off));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	if (r > 1.0) discard;
	vec3 color = vec3(0.012);
	float ink = 0.0;
	float first = kind == 0 ? 3.9 : 2.5;
	float sweep = kind == 0 ? 4.7 : 1.86;
	int marks = kind == 0 ? 17 : 9;
	for (int i = 0; i < marks; i++) {
		float a = first - sweep * float(i) / float(marks - 1);
		bool major = i % (kind == 0 ? 2 : 4) == 0;
		ink = max(ink, box_line(p, vec2(cos(a), sin(a)), major ? 0.66 : 0.76, 0.88, major ? 0.03 : 0.015));
	}
	// Zona de reserva em vermelho.
	float angle = atan(p.y, p.x);
	float red = kind == 1 && r > 0.72 && r < 0.8 && angle > first - sweep * 0.16 && angle < first + 0.02 ? 1.0 : 0.0;
	color = mix(color, vec3(0.86, 0.82, 0.68), ink);
	color = mix(color, vec3(0.6, 0.05, 0.02), red);
	float a = first - sweep * clamp(value, 0.0, 1.0);
	float needle = box_line(p, vec2(cos(a), sin(a)), -0.16, 0.8, 0.028);
	color = mix(color, vec3(0.85, 0.22, 0.03), needle);
	color = mix(color, vec3(0.05), 1.0 - smoothstep(0.1, 0.13, r));
	float rim = smoothstep(0.92, 0.95, r);
	color = mix(color, vec3(0.5), rim);
	ALBEDO = color;
	METALLIC = rim * 0.9;
	ROUGHNESS = 0.3;
	EMISSION = (color * vec3(1.0, 0.72, 0.4)) * (1.0 - rim) * mix(0.35, 1.1, glow);
}
