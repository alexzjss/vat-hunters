shader_type spatial;

uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	float road = smoothstep(0.04, 0.9, COLOR.r + (texture(earth, UV * 2.2).r - 0.4) * 0.18);
	vec3 forest = texture(earth, UV).rgb * mix(vec3(0.91, 0.85, 0.76), vec3(0.79, 0.89, 0.67), COLOR.g);
	vec2 track_uv = UV * 1.34;
	float mud_grit = texture(mud_roughness, track_uv).r;
	float rut = 1.0 - smoothstep(0.12, 0.46, abs(COLOR.b * 2.0 - 0.61 + sin(UV.y * 2.6) * 0.08));
	float damp = max(rut * 0.81, smoothstep(0.25, 0.75, 1.0 - mud_grit) * 0.69);
	vec3 track = texture(mud, track_uv).rgb * mix(vec3(0.99, 0.91, 0.80), vec3(0.62, 0.60, 0.54), damp);
	ALBEDO = mix(forest, track, road);
	NORMAL_MAP = mix(texture(earth_normal, UV).rgb, texture(mud_normal, track_uv).rgb, road);
	NORMAL_MAP_DEPTH = mix(0.72, 0.95 - damp * 0.44, road);
	float forest_grit = texture(earth_roughness, UV).r;
	ROUGHNESS = mix(mix(0.65, 0.91, forest_grit), mix(0.66 + mud_grit * 0.17, 0.23 + mud_grit * 0.18, damp), road);
	SPECULAR = mix(0.29, mix(0.36, 0.65, damp), road);
}
