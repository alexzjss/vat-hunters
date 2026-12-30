shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never;
// Terra seca por cima da pele, só em volta das mãos (posições no mundo).

uniform vec3 hand_a = vec3(0.0, -99.0, 0.0);
uniform vec3 hand_b = vec3(0.0, -99.0, 0.0);
uniform float amount = 0.0;
varying vec3 world;

float hash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.0006;
}

void fragment() {
	float near = min(distance(world, hand_a), distance(world, hand_b));
	vec3 at = world - (distance(world, hand_a) < distance(world, hand_b) ? hand_a : hand_b);
	at += 0.006 * vec3(noise(at * 90.0 + 3.0), noise(at * 90.0 + 21.0), noise(at * 90.0 + 47.0));
	float blotch = noise(at * 32.0 + 9.0) * 0.45 + noise(at * 83.0 + 31.0) * 0.33 + noise(at * 210.0 + 5.0) * 0.22;
	ALBEDO = mix(vec3(0.085, 0.056, 0.036), vec3(0.17, 0.12, 0.08), blotch);
	ROUGHNESS = 0.95;
	ALPHA = amount * smoothstep(0.15, 0.09, near) * smoothstep(0.30, 0.78, blotch);
}
