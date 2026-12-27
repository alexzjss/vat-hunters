shader_type spatial;

uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	float road = smoothstep(0.04, 0.9, COLOR.r + (texture(earth, UV * 2.2).r - 0.4) * 0.18);
	vec3 forest = texture(earth, UV).rgb * mix(vec3(0.74, 0.72, 0.67), vec3(0.63, 0.75, 0.53), COLOR.g);
	vec3 track = texture(gravel, UV * 1.4).rgb * vec3(0.83, 0.74, 0.63);
	ALBEDO = mix(forest, track, road);
	NORMAL_MAP = mix(texture(earth_normal, UV).rgb, texture(gravel_normal, UV * 1.4).rgb, road);
	NORMAL_MAP_DEPTH = 0.87;
	ROUGHNESS = mix(0.87, mix(0.28, 0.45, texture(gravel, UV * 1.4).r), road);
	SPECULAR = mix(0.24, 0.54, road);
}
