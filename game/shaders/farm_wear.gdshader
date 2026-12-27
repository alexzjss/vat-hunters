shader_type spatial;

uniform bool wet = false;
uniform vec4 surface_color : source_color;
uniform float seed = 0.0;

float hash_at(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_at(cell), hash_at(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_at(cell + vec2(0.0, 1.0)), hash_at(cell + 1.0), f.x), f.y);
}

void fragment() {
	vec2 uv = UV + seed;
	float islands = noise_at(uv * vec2(8.0, 6.0));
	float grit = noise_at(uv * vec2(57.0, 85.0));
	float radius = length(UV * 2.0 - 1.0);
	float boundary = radius + (islands - 0.5) * 0.49 + (grit - 0.5) * 0.10;
	if (wet) {
		float rim = smoothstep(0.72, 0.91, boundary);
		vec3 ripples = normalize(vec3((islands - 0.5) * 0.08, 1.0, (grit - 0.5) * 0.037));
		NORMAL = normalize(mat3(VIEW_MATRIX) * ripples);
		float grazing = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
		ALBEDO = surface_color.rgb * mix(0.60, 1.44, rim);
		EMISSION = vec3(0.056, 0.073, 0.086) * grazing * (1.0 - rim);
		ROUGHNESS = mix(0.075, 0.12, rim);
		SPECULAR = 0.90;
		ALPHA = 0.95 * (1.0 - smoothstep(0.79, 1.03, boundary));
	} else {
		float streaks = noise_at(uv * vec2(47.0, 4.5));
		ALBEDO = surface_color.rgb * (0.45 + 0.55 * grit + 0.42 * streaks);
		ROUGHNESS = 0.86;
		ALPHA = (1.0 - smoothstep(0.16, 0.99, boundary)) * smoothstep(0.24, 0.68, islands * 0.6 + streaks * 0.4);
	}
}
