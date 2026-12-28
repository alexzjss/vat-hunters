shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled, specular_schlick_ggx;

uniform sampler2D normal_noise : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 water_color : source_color = vec4(0.055, 0.105, 0.115, 0.82);
uniform vec4 highlight_color : source_color = vec4(0.34, 0.48, 0.54, 1.0);
uniform float roughness = 0.16;
uniform float wave_scale = 0.12;
uniform float flow_speed = 0.018;
uniform float opacity = 0.82;
uniform float emission_strength = 0.04;

void fragment() {
	vec2 uv = UV * wave_scale;
	vec3 n1 = texture(normal_noise, uv + vec2(TIME * flow_speed, TIME * flow_speed * 0.37)).xyz * 2.0 - 1.0;
	vec3 n2 = texture(normal_noise, uv * 2.7 - vec2(TIME * flow_speed * 1.8, TIME * flow_speed * 0.52)).xyz * 2.0 - 1.0;
	vec3 ripple = normalize(vec3(n1.xy * 0.42 + n2.xy * 0.22, 1.0));
	NORMAL_MAP = ripple * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.42;
	float fresnel = pow(1.0 - clamp(dot(normalize(VIEW), NORMAL), 0.0, 1.0), 3.0);
	float foam = smoothstep(0.58, 0.92, n2.x * 0.5 + 0.5) * 0.16;
	ALBEDO = mix(water_color.rgb, highlight_color.rgb, fresnel * 0.42 + foam);
	ROUGHNESS = roughness;
	SPECULAR = 0.62;
	EMISSION = ALBEDO * emission_strength;
	ALPHA = clamp(opacity + fresnel * 0.12 + foam * 0.2, 0.0, 1.0);
}
