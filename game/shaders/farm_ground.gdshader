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
	float axle = COLOR.b * 2.0 - 0.68 + sin(UV.y * 2.6) * 0.065;
	float rut = 1.0 - smoothstep(0.07, 0.28, abs(axle));
	float berm = 1.0 - smoothstep(0.02, 0.15, abs(abs(axle) - 0.28));
	float damp = max(rut * 0.86, smoothstep(0.25, 0.75, 1.0 - mud_grit) * 0.58);
	vec3 track = texture(mud, track_uv).rgb * mix(vec3(1.0, 0.94, 0.86), vec3(0.58, 0.56, 0.51), damp);
	track *= 1.0 + berm * 0.13;
	ALBEDO = mix(forest, track, road);
	vec3 earth_n = texture(earth_normal, UV).xyz * 2.0 - 1.0;
	vec3 mud_n = texture(mud_normal, track_uv).xyz * 2.0 - 1.0;
	float relief = (-0.048 * rut + 0.021 * berm) * road;
	mat2 uv_gradient = mat2(dFdx(UV), dFdy(UV));
	float uv_area = determinant(uv_gradient);
	if (abs(uv_area) > 0.00000001) {
		vec2 grade = transpose(inverse(uv_gradient)) * vec2(dFdx(relief), dFdy(relief));
		mud_n.xy -= clamp(grade, vec2(-0.6), vec2(0.6)) * 0.54;
	}
	NORMAL_MAP = normalize(mix(earth_n, mud_n, road)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.78, 1.0 - damp * 0.26, road);
	float forest_grit = texture(earth_roughness, UV).r;
	ROUGHNESS = mix(mix(0.65, 0.91, forest_grit), mix(0.66 + mud_grit * 0.17, 0.23 + mud_grit * 0.18, damp), road);
	SPECULAR = mix(0.29, mix(0.36, 0.65, damp), road);
}
