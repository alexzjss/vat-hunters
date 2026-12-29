shader_type spatial;

// Asfalto contínuo: o carro fica parado e a estrada corre por baixo dele.
uniform float travel = 0.0;
uniform sampler2D gravel : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = vec2(at.x, at.z - travel);
	float grain = noise(p * 26.0) * 0.5 + noise(p * 7.0) * 0.5;
	float patch = noise(p * vec2(0.7, 0.12));
	vec3 col = vec3(0.030, 0.028, 0.032) * (0.7 + grain * 0.7 + patch * 0.35);
	// Trilhas dos pneus, mais lisas.
	float tracks = 1.0 - smoothstep(0.1, 0.55, abs(abs(abs(at.x) - 1.75) - 0.8));
	float x = abs(at.x);
	float centre = (1.0 - smoothstep(0.035, 0.055, abs(x - 0.11)));
	float edge = 1.0 - smoothstep(0.05, 0.075, abs(x - 3.45));
	float wear = 0.55 + 0.45 * noise(p * 3.0);
	col = mix(col, vec3(0.55, 0.34, 0.02) * wear, centre);
	col = mix(col, vec3(0.45, 0.45, 0.42) * wear, edge);
	// Trincas remendadas com piche e a brita do asfalto em relevo.
	vec2 bend = p * vec2(1.3, 0.55) + vec2(noise(p * 1.7), noise(p * 2.3 + 7.0)) * 1.4;
	float crack = (1.0 - smoothstep(0.012, 0.03, abs(noise(bend) - 0.5))) * smoothstep(0.55, 0.75, noise(p * 0.23 + 3.0));
	col = mix(col, vec3(0.012), crack * 0.22 * (1.0 - max(centre, edge)));
	ALBEDO = col;
	NORMAL_MAP = texture(gravel, p * 0.9).rgb;
	NORMAL_MAP_DEPTH = 0.7 * (1.0 - tracks * 0.6);
	ROUGHNESS = mix(mix(0.82, 0.55, tracks) - patch * 0.15, 0.75, crack);
	SPECULAR = 0.3;
}
