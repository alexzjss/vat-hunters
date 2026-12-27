shader_type canvas_item;
render_mode unshaded;

uniform float severity : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(123.4, 377.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float wet = noise(UV * vec2(11.0, 8.0));
	float grain = noise(UV * vec2(58.0, 38.0));
	float radius = length(p * vec2(1.0, 0.91));
	float edge = smoothstep(0.94 - severity * 0.25, 1.19,
		radius + (wet - 0.48) * 0.16 + (grain - 0.5) * 0.035);
	float clot = smoothstep(0.37, 0.75, wet * 0.65 + grain * 0.35);
	float pulse = 0.94 + sin(TIME * 3.8) * 0.06 * severity;
	vec3 blood = mix(vec3(0.51, 0.105, 0.12), vec3(0.30, 0.035, 0.045), clot);
	COLOR = vec4(blood, edge * pow(severity, 0.72) * pulse * (0.55 + 0.42 * clot));
}
