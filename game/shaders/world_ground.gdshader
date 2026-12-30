shader_type spatial;
// O chão do Vale de Alkor: a altura vem do mapa de relevo, igual à da colisão.

uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform vec4 traps[9];
uniform float half_size = 2000.0;
uniform float cell = 2.0;

varying vec3 world;

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)),
		dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float level(vec2 at) {
	return texelFetch(height_map, clamp(ivec2(round((at + half_size) / cell)), ivec2(0), ivec2(2000)), 0).r;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// A saia (y negativo) esconde a fresta entre blocos de detalhe diferente.
	float skirt = VERTEX.y;
	VERTEX.y = level(world.xz) + skirt;
	world.y = VERTEX.y;
	float s = cell;
	NORMAL = normalize(vec3(level(world.xz - vec2(s, 0)) - level(world.xz + vec2(s, 0)), 2.0 * s,
		level(world.xz - vec2(0, s)) - level(world.xz + vec2(0, s))));
}

void fragment() {
	vec4 g = texture(ground_map, (world.xz + half_size + cell * 0.5) / (2001.0 * cell));
	float fine = grain(world.xz * 1.7);
	float broad = grain(world.xz * 0.09);
	float road = g.r * 25.5;
	vec3 grass = mix(vec3(0.10, 0.115, 0.055), vec3(0.17, 0.155, 0.09), broad) * (0.75 + fine * 0.5);
	vec3 woods = mix(vec3(0.055, 0.05, 0.035), vec3(0.10, 0.075, 0.045), fine);
	vec3 color = mix(grass, woods, smoothstep(0.2, 0.6, g.a));
	float steep = 1.0 - normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	color = mix(color, vec3(0.16, 0.155, 0.15) * (0.7 + fine * 0.5), smoothstep(0.18, 0.34, steep));
	color = mix(color, vec3(0.30, 0.27, 0.2) * (0.8 + fine * 0.3), smoothstep(1.2, 0.2, world.y) );
	float rough = 0.95;
	// Asfalto com faixa de borda; terra com trilhos de pneu.
	float lane = 1.0 - smoothstep(3.1, 3.5, road + (fine - 0.5) * 0.25);
	float shoulder = 1.0 - smoothstep(3.4, 5.4, road + (fine - 0.5) * 1.2);
	vec3 dirt = mix(vec3(0.16, 0.115, 0.07), vec3(0.22, 0.165, 0.105), fine);
	float rut = 1.0 - smoothstep(0.15, 0.55, abs(road - 0.95));
	dirt *= 1.0 - rut * 0.35;
	vec3 tar = vec3(0.052, 0.053, 0.056) * (0.8 + fine * 0.35);
	float edge = smoothstep(0.09, 0.03, abs(road - 2.85));
	tar = mix(tar, vec3(0.42, 0.41, 0.37), edge * step(0.32, fine + 0.18));
	float is_dirt = step(0.25, g.g);
	color = mix(color, dirt * 0.9, shoulder * 0.8);
	color = mix(color, mix(tar, dirt, is_dirt), lane);
	rough = mix(rough, mix(0.7, 0.85 - rut * 0.25, is_dirt), lane);
	float snow = smoothstep(0.35, 0.65, g.b + (fine - 0.5) * 0.25);
	vec3 white = vec3(0.40, 0.43, 0.48) * (0.85 + fine * 0.15);
	color = mix(color, white, snow * (1.0 - lane * (0.35 + rut * 0.45)) * (1.0 - smoothstep(0.3, 0.45, steep)));
	for (int i = 0; i < 9; i++) {
		float d = distance(world.xz, traps[i].xy) + (fine - 0.5) * 2.0;
		float inside = (1.0 - smoothstep(5.5, 8.5, d)) * (1.0 - smoothstep(4.0, 5.2, road)) * step(0.5, traps[i].z);
		bool mud = traps[i].z < 1.5;
		color = mix(color, mud ? vec3(0.045, 0.028, 0.016) : vec3(0.62, 0.66, 0.72), inside);
		rough = mix(rough, mud ? 0.12 + fine * 0.2 : 0.9, inside);
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
