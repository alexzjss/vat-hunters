shader_type spatial;
// Pista de perto. UV.x: metros a partir do eixo; UV.y: metros ao longo do trecho.
// COLOR.r: 1 asfalto, 0 terra; COLOR.g: neve; COLOR.b: cruzamento, sem pintura nem trilhos.
render_mode depth_draw_opaque;

uniform sampler2D asphalt_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 world;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = world.xz;
	float x = abs(UV.x);
	float grit = noise(p * 5.0) * 0.6 + noise(p * 17.0) * 0.4;
	float patches = noise(vec2(UV.x * 0.5, UV.y * 0.09));
	float tracks = 1.0 - smoothstep(0.15, 0.55, abs(abs(x - 1.55) - 0.72));
	float marked = 1.0 - COLOR.b;
	tracks *= marked;
	// Asfalto cinza gasto, com emendas, trincas, trilhas lisas e tinta falhada.
	vec3 tar = texture(asphalt_tex, p * 0.22).rgb;
	tar = vec3(dot(tar, vec3(0.333))) * vec3(0.36, 0.365, 0.38) * (0.75 + 0.45 * patches);
	tar *= 1.0 - tracks * 0.16;
	float worn = smoothstep(0.28, 0.62, noise(p * 2.6) * 0.6 + noise(p * 9.0) * 0.4);
	float edge = 1.0 - smoothstep(0.05, 0.075, abs(x - 2.95));
	float dash = step(fract(UV.y / 9.0), 0.42);
	float centre = (1.0 - smoothstep(0.05, 0.07, x)) * dash;
	tar = mix(tar, vec3(0.36, 0.35, 0.31), edge * worn * 0.85 * marked);
	tar = mix(tar, vec3(0.42, 0.27, 0.05), centre * worn * 0.9 * marked);
	float low = noise(p * vec2(0.33, 0.33) + 11.0) * 0.7 + noise(p * 1.4) * 0.3 + tracks * 0.05;
	float puddle = smoothstep(0.79, 0.85, low);
	float damp = smoothstep(0.58, 0.82, low);
	tar *= 1.0 - 0.35 * damp;
	// Terra batida: trilhos fundos, lombo de capim ralo no meio, barro nas baixas.
	vec3 dirt = mix(texture(dirt_tex, p * 0.31).rgb, texture(dirt_tex, p * 0.083).rgb, 0.4);
	dirt *= vec3(0.98, 0.86, 0.72);
	float rut = 1.0 - smoothstep(0.2, 0.62, abs(x - 0.92 + 0.12 * (noise(vec2(UV.y * 0.2, 3.0)) - 0.5)));
	rut *= mix(0.35, 1.0, marked);
	dirt *= 1.0 - rut * 0.4 - damp * 0.18;
	float strip = (1.0 - smoothstep(0.2, 0.62, x + (grit - 0.5) * 0.5)) * smoothstep(0.4, 0.6, noise(vec2(UV.y * 0.12, 9.0)));
	dirt = mix(dirt, vec3(0.085, 0.095, 0.05) * (0.7 + grit), strip * 0.75 * marked);
	float paved = step(0.5, COLOR.r);
	vec3 color = mix(dirt, tar, paved);
	float wet = puddle * mix(rut * 0.9, 0.8, paved);
	vec3 normal = mix(texture(dirt_nor, p * 0.31).rgb, texture(asphalt_nor, p * 0.22).rgb, paved);
	float rough = mix(mix(0.92, 0.6, damp * (0.4 + rut * 0.6)), mix(0.86, 0.5, damp), paved);
	// Neve pisada: sobra nas bordas e entre os trilhos.
	float pack = smoothstep(0.35, 0.65, COLOR.g + (grit - 0.5) * 0.5);
	float cleared = max(rut, tracks * 0.8) * (0.55 + 0.3 * noise(p * 0.8));
	vec3 white = vec3(0.50, 0.54, 0.6) * (0.82 + 0.25 * grit);
	color = mix(color, mix(white, color * 0.8 + white * 0.18, cleared), pack);
	rough = mix(rough, 0.6, pack);
	wet *= 1.0 - pack;
	color = mix(color, color * 0.35, wet);
	ALBEDO = color;
	NORMAL_MAP = mix(normal, vec3(0.5, 0.5, 1.0), wet);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(rough, 0.05, wet);
	SPECULAR = mix(0.32, 0.6, wet);
	// A borda se desfaz no acostamento.
	float limit = mix(3.05, 3.35, paved) + (noise(p * 1.3) - 0.5) * mix(0.9, 0.35, paved) + (grit - 0.5) * 0.3;
	ALPHA = 1.0 - smoothstep(limit - 0.22, limit + 0.1, x);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
