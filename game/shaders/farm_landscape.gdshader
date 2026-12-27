shader_type spatial;
render_mode cull_disabled;

uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	float strata = texture(rock, UV * 0.15).r;
	float exposed = smoothstep(0.40, 0.81, COLOR.r * 0.66 + strata * 0.48 + COLOR.g * 0.27);
	vec3 pine = texture(forest, UV * 0.62).rgb * vec3(0.71, 0.87, 0.81) + vec3(0.026, 0.046, 0.041);
	vec3 shale = texture(rock, UV * 0.54).rgb * vec3(0.94, 1.04, 1.13) + vec3(0.032, 0.04, 0.052);
	ALBEDO = mix(pine, shale, exposed) * mix(1.0, 0.84, COLOR.b);
	NORMAL_MAP = texture(rock_normal, UV * 0.54).rgb;
	NORMAL_MAP_DEPTH = exposed * 0.60;
	ROUGHNESS = mix(0.93, 0.79, exposed);
}
