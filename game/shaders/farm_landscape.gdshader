shader_type spatial;
render_mode cull_disabled;

uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool treeline = false;
uniform vec3 haze_color : source_color = vec3(0.43, 0.48, 0.51);

varying vec3 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float distance_veil = smoothstep(29.0, 113.0, distance(CAMERA_POSITION_WORLD.xz, world_at.xz));
	float drift = sin(world_at.x * 0.074 + world_at.z * 0.065 + TIME * 0.031) * 3.2
		+ cos(world_at.x * 0.162 - world_at.z * 0.058 - TIME * 0.019) * 1.25;
	float low_bank = 1.0 - smoothstep(6.0, 18.0, world_at.y + drift);
	float upper_bank = 1.0 - smoothstep(2.2, 8.0, abs(world_at.y - 15.0 - COLOR.b * 17.0 + drift * 1.7));
	float haze = min(0.81, (low_bank * 0.56 + upper_bank * 0.36 + COLOR.b * 0.27) * (0.56 + distance_veil * 0.40));
	vec3 surface_color;
	if (treeline) {
		surface_color = mix(vec3(0.018, 0.032, 0.029), vec3(0.059, 0.084, 0.071), COLOR.r);
		ROUGHNESS = 0.93;
	} else {
		float strata = texture(rock, UV * 0.15).r;
		float exposed = smoothstep(0.40, 0.81, COLOR.r * 0.66 + strata * 0.48 + COLOR.g * 0.27);
		vec3 pine = texture(forest, UV * 0.62).rgb * vec3(0.71, 0.87, 0.81) + vec3(0.026, 0.046, 0.041);
		vec3 shale = texture(rock, UV * 0.54).rgb * vec3(0.94, 1.04, 1.13) + vec3(0.032, 0.04, 0.052);
		surface_color = mix(pine, shale, exposed) * mix(1.0, 0.84, COLOR.b);
		NORMAL_MAP = texture(rock_normal, UV * 0.54).rgb;
		NORMAL_MAP_DEPTH = exposed * 0.60 * (1.0 - haze);
		ROUGHNESS = mix(0.93, 0.79, exposed);
	}
	ALBEDO = surface_color * (1.0 - haze);
	EMISSION = haze_color * haze * 0.67;
}
