shader_type spatial;

uniform bool wet = false;
uniform vec4 surface_color : source_color;
uniform float seed = 0.0;
uniform sampler2D sky_reflection : source_color, repeat_enable, filter_linear_mipmap;
uniform bool has_sky_reflection = false;
uniform sampler2D planar_reflection : filter_linear, repeat_disable;
uniform bool has_planar_reflection = false;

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
		float rim = smoothstep(0.77, 0.91, boundary);
		vec2 ripple = vec2((islands - 0.5) * 0.019, (grit - 0.5) * 0.009);
		if (has_planar_reflection) {
			ripple += 0.007 * sin(uv * vec2(49.0, 36.0) + TIME * vec2(0.67, -0.51));
		}
		vec3 ripples = normalize(vec3(ripple.x, 1.0, ripple.y));
		NORMAL = normalize(mat3(VIEW_MATRIX) * ripples);
		float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		vec2 panorama_uv = vec2((atan(ray.x, -ray.z) + 0.72) / TAU, acos(clamp(ray.y, 0.0, 1.0)) / PI);
		vec3 sky = has_sky_reflection ? textureLod(sky_reflection, panorama_uv, 1.0).rgb : vec3(0.26, 0.32, 0.39);
		ALBEDO = surface_color.rgb * mix(0.79, 0.48, rim);
		vec3 reflected_sky = sky / (vec3(0.65) + sky);
		vec3 reflection = reflected_sky * vec3(0.64, 0.74, 0.78) * mix(0.02, 0.19, grazing);
		if (has_planar_reflection) {
			vec2 mirror_uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + NORMAL.xy * 0.012;
			vec2 edge = min(mirror_uv, 1.0 - mirror_uv);
			float inside = smoothstep(0.0, 0.055, min(edge.x, edge.y));
			vec3 scene = texture(planar_reflection, mirror_uv).rgb;
			reflection = mix(reflection, reflection * 0.65 + scene * mix(0.15, 0.87, grazing), inside * 0.86);
		}
		EMISSION = reflection * (1.0 - rim);
		ROUGHNESS = mix(0.035, 0.27, rim);
		SPECULAR = mix(0.68, 0.42, rim);
		ALPHA = 1.0 - smoothstep(0.94, 1.01, boundary);
	} else {
		float streaks = noise_at(uv * vec2(47.0, 4.5));
		ALBEDO = surface_color.rgb * (0.45 + 0.55 * grit + 0.42 * streaks);
		ROUGHNESS = 0.86;
		ALPHA = (1.0 - smoothstep(0.16, 0.99, boundary)) * smoothstep(0.24, 0.68, islands * 0.6 + streaks * 0.4);
	}
}
