shader_type spatial;
// O chão do Vale de Alkor: a altura vem do mapa de relevo, igual à da colisão; o
// piso mistura capim, folhas, rocha, neve, terra e asfalto pelo mapa de superfície.

uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform sampler2D grass_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D woods_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D woods_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cliff_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 traps[9];
uniform vec4 holes[16];
uniform int hole_count = 0;
uniform float half_size = 2000.0;
uniform float cell = 2.0;

varying vec3 world;
varying vec3 face;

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
	// Sob a pista o chão desce um dedo, só no desenho, para não furar a fita da estrada.
	float under_road = textureLod(ground_map, (world.xz + half_size + cell * 0.5) / (2001.0 * cell), 0.0).r * 25.5;
	VERTEX.y -= 0.11 * (1.0 - smoothstep(2.9, 3.9, under_road));
	float s = cell;
	NORMAL = normalize(vec3(level(world.xz - vec2(s, 0)) - level(world.xz + vec2(s, 0)), 2.0 * s,
		level(world.xz - vec2(0, s)) - level(world.xz + vec2(0, s))));
	face = NORMAL;
	TANGENT = normalize(cross(vec3(0.0, 0.0, 1.0), NORMAL));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
}

// Duas escalas da mesma textura, para a repetição não aparecer de longe.
vec3 twice(sampler2D tex, vec2 p, float broad) {
	return mix(texture(tex, p).rgb, texture(tex, p * 0.23 + 0.37).rgb, 0.35 + 0.3 * broad);
}

void fragment() {
	for (int i = 0; i < hole_count; i++) {
		if (all(greaterThan(world.xz, holes[i].xy)) && all(lessThan(world.xz, holes[i].zw))) discard;
	}
	vec4 g = texture(ground_map, (world.xz + half_size + cell * 0.5) / (2001.0 * cell));
	vec2 p = world.xz;
	float fine = grain(p * 1.7);
	float broad = grain(p * 0.045) * 0.6 + grain(p * 0.17) * 0.4;
	float road = g.r * 25.5;
	float steep = 1.0 - normalize(face).y;
	// Capim frio e ralo, com manchas secas.
	vec3 grass = twice(grass_tex, p * 0.19, broad);
	float luma = dot(grass, vec3(0.3, 0.6, 0.1));
	grass = mix(vec3(luma), grass, 0.34) * mix(vec3(0.6, 0.66, 0.52), vec3(1.0, 0.9, 0.66), smoothstep(0.35, 0.75, broad));
	vec3 normal = texture(grass_nor, p * 0.19).rgb;
	vec3 woods = twice(woods_tex, p * 0.36, broad) * vec3(0.62, 0.6, 0.55);
	woods = mix(woods, woods * vec3(0.55, 0.95, 0.5), smoothstep(0.55, 0.8, grain(p * 0.31)) * 0.7);
	float under = smoothstep(0.12, 0.5, g.a + (fine - 0.5) * 0.2);
	vec3 color = mix(grass, woods, under);
	normal = mix(normal, texture(woods_nor, p * 0.36).rgb, under);
	// Rocha nas encostas, projetada de lado.
	vec2 wall = abs(face.x) > abs(face.z) ? world.zy : world.xy;
	float rocky = smoothstep(0.16, 0.3, steep + (fine - 0.5) * 0.08);
	vec3 stone = twice(cliff_tex, mix(p, wall, smoothstep(0.2, 0.5, steep)) * 0.13, broad);
	stone = mix(vec3(dot(stone, vec3(0.333))), stone, 0.25) * 0.62;
	color = mix(color, stone, rocky);
	normal = mix(normal, texture(cliff_nor, mix(p, wall, smoothstep(0.2, 0.5, steep)) * 0.13).rgb, rocky);
	// Praia e margem.
	float shore = smoothstep(1.4, 0.3, world.y);
	vec3 mud = twice(dirt_tex, p * 0.3, broad);
	color = mix(color, mud * vec3(1.25, 1.12, 0.95), shore);
	float rough = mix(0.95, 0.55, shore * smoothstep(0.6, 0.1, world.y));
	// Acostamento de terra e a pista de longe (de perto há a malha da estrada).
	float shoulder = 1.0 - smoothstep(3.2, 5.6, road + (fine - 0.5) * 1.8 + (broad - 0.5) * 1.2);
	color = mix(color, mud * 0.8, shoulder);
	normal = mix(normal, texture(dirt_nor, p * 0.3).rgb, shoulder);
	float is_dirt = step(0.25, g.g);
	float lane = 1.0 - smoothstep(3.0, 3.5, road);
	vec3 far_road = mix(vec3(0.075, 0.076, 0.08), mud * 0.95, is_dirt);
	color = mix(color, far_road, lane);
	// Neve: assenta no plano e afina na encosta e sob a mata.
	float snow = smoothstep(0.35, 0.62, g.b + (fine - 0.5) * 0.28 + (broad - 0.5) * 0.2);
	snow *= 1.0 - smoothstep(0.26, 0.42, steep);
	snow *= 1.0 - 0.35 * under * fine;
	snow *= 1.0 - lane * 0.45;
	color = mix(color, vec3(0.52, 0.56, 0.62) * (0.9 + 0.12 * broad), snow);
	normal = mix(normal, texture(snow_nor, p * 0.12).rgb, snow);
	rough = mix(rough, 0.72, snow);
	for (int i = 0; i < 9; i++) {
		if (traps[i].z < 0.5) continue;
		float d = distance(p, traps[i].xy) + (fine - 0.5) * 2.4;
		float inside = (1.0 - smoothstep(5.0, 8.5, d)) * (1.0 - smoothstep(3.6, 6.0, road));
		bool wet = traps[i].z < 1.5;
		float pool = smoothstep(0.45, 0.6, grain(p * 0.7 + 3.0));
		color = mix(color, wet ? mix(vec3(0.05, 0.032, 0.02), vec3(0.018, 0.015, 0.012), pool) : vec3(0.7, 0.75, 0.82), inside);
		rough = mix(rough, wet ? mix(0.35, 0.05, pool) : 0.7, inside);
		normal = mix(normal, vec3(0.5, 0.5, 1.0), inside * (wet ? pool : 0.6));
	}
	ALBEDO = color;
	NORMAL_MAP = normal;
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
